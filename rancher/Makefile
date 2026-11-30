.PHONY: up down password

up:
	terraform init -input=false
	terraform apply -auto-approve

# The Rancher chart's post-delete job fails on kind, and deleting the cluster removes every release anyway,
# so the releases are dropped from state before destroy instead of being uninstalled.
down:
	terraform state list | grep '^helm_release\.' | xargs -r terraform state rm
	terraform destroy -auto-approve

password:
	@terraform output -raw admin_password; echo
