# =============================================================================
# TruSSINet Makefile - Simple Commands for Everything
# =============================================================================
# Like Bevel, but simpler! Just run: make deploy
# =============================================================================

.PHONY: help deploy teardown restart status clean logs test

# Default target
.DEFAULT_GOAL := help

##@ General

help: ## Display this help
	@awk 'BEGIN {FS = ":.*##"; printf "Usage:\n  make <target>\n"} /^[a-zA-Z_-]+:.*?##/ { printf "  %-15s %s\n", $$1, $$2 } /^##@/ { printf "\n%s\n", substr($$0, 5) } ' $(MAKEFILE_LIST)

##@ Deployment

deploy: ## Deploy entire infrastructure (one command!)
	@bash deploy-all.sh up

teardown: ## Delete entire infrastructure
	@bash deploy-all.sh down

restart: ## Restart all services
	@bash deploy-all.sh restart

status: ## Show infrastructure status
	@bash deploy-all.sh status

##@ Development

logs-issuer: ## Show issuer agent logs
	@kubectl logs -n trussinet -l app=issuer-agent --tail=100 -f

logs-holder: ## Show holder agent logs
	@kubectl logs -n trussinet -l app=holder-agent --tail=100 -f

logs-verifier: ## Show verifier agent logs
	@kubectl logs -n trussinet -l app=verifier-agent --tail=100 -f

logs-postgres: ## Show PostgreSQL logs
	@kubectl logs -n trussinet postgres-0 --tail=100 -f

logs-blockchain: ## Show blockchain node logs
	@kubectl logs -n trussinet indy-node1-0 --tail=100 -f

##@ Database

db-clear: ## Clear PostgreSQL data
	@kubectl delete statefulset postgres -n trussinet
	@kubectl delete pvc postgres-storage -n trussinet
	@sleep 5
	@kubectl apply -f gke-manifests/03-storage/postgres-pvc.yaml
	@kubectl apply -f gke-manifests/05-postgres/postgres-statefulset.yaml

db-shell: ## Open PostgreSQL shell
	@kubectl exec -it postgres-0 -n trussinet -- psql -U trueindypostgres -d acapy_wallet

##@ Blockchain

trustee-register: ## Register Trustee on ledger
	@bash register-trusty-k8s.sh

cli-shell: ## Open Indy CLI interactive shell
	@kubectl exec -it -n trussinet $$(kubectl get pod -n trussinet -l app=indy-cli -o jsonpath='{.items[0].metadata.name}') -- indy-cli

##@ Docker Images

build-images: ## Build all Docker images
	@docker build -t gcr.io/project-pallavi-tarke/issuer-agent:latest agents/aca-py/issuer/
	@docker build -t gcr.io/project-pallavi-tarke/holder-agent:latest agents/aca-py/holder/
	@docker build -t gcr.io/project-pallavi-tarke/verifier-agent:latest agents/aca-py/verifier/

push-images: ## Push Docker images to GCR
	@docker push gcr.io/project-pallavi-tarke/issuer-agent:latest
	@docker push gcr.io/project-pallavi-tarke/holder-agent:latest
	@docker push gcr.io/project-pallavi-tarke/verifier-agent:latest

rebuild-deploy: build-images push-images ## Rebuild images and redeploy agents
	@kubectl rollout restart deployment -n trussinet issuer-agent
	@kubectl rollout restart deployment -n trussinet holder-agent
	@kubectl rollout restart deployment -n trussinet verifier-agent

##@ Testing

test-connections: ## Test all service URLs
	@curl -k -s https://issuer.truscholar.io/status
	@curl -k -s https://holder.truscholar.io/status
	@curl -k -s https://verifier.truscholar.io/status

health-check: ## Complete health check
	@bash check-cluster-health.sh

##@ Quick Actions

quick-deploy: deploy test-connections ## Deploy and test

full-reset: teardown deploy trustee-register ## Complete reset and redeploy
