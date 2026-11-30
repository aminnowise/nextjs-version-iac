.PHONY: image chart-repo up test down

image:
	./scripts/build-image.sh

# Runs in the foreground. Start it in a separate terminal before `make up`.
chart-repo:
	./scripts/serve-local-chart.sh

up:
	terraform init -input=false
	terraform apply -auto-approve

test:
	curl -fsS --retry 10 --retry-delay 2 --retry-connrefused --retry-all-errors http://localhost:8080/api/version

down:
	terraform destroy -auto-approve
