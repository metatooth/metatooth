METATOOTH_API_BRANCH ?= local
ANSIBLE_INVENTORY ?= ansible/inventory

.PHONY: all certs database build deploy

all: deploy

# Issue/renew the TLS certificate on the balancers (run before first deploy).
certs:
	ansible-playbook -i ${ANSIBLE_INVENTORY} ansible/certs.yml

# Create the role, database, schema and backup job on the database server.
database:
	ansible-playbook -i ${ANSIBLE_INVENTORY} ansible/database.yml

build:
	./build.sh ${METATOOTH_API_BRANCH}

deploy: build
	ansible-playbook -i ${ANSIBLE_INVENTORY} ansible/deploy.yml
