METATOOTH_API_BRANCH ?= local
ANSIBLE_INVENTORY ?= ansible/inventory

.PHONY: all check_inventory certs database build deploy

all: deploy

# Ansible only warns about an inventory it cannot read, and then does nothing.
check_inventory:
	@test -e "${ANSIBLE_INVENTORY}" || { \
		echo "No inventory at '${ANSIBLE_INVENTORY}'. Set ANSIBLE_INVENTORY."; exit 1; }

# Issue/renew the TLS certificate on the balancers (run before first deploy).
certs: check_inventory
	ansible-playbook -i "${ANSIBLE_INVENTORY}" ansible/certs.yml

# Create the role, database, schema and backup job on the database server.
database: check_inventory
	ansible-playbook -i "${ANSIBLE_INVENTORY}" ansible/database.yml

build:
	./build.sh ${METATOOTH_API_BRANCH}

deploy: check_inventory build
	ansible-playbook -i "${ANSIBLE_INVENTORY}" ansible/deploy.yml
