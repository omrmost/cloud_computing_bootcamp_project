#!/usr/bin/env bash
set -Eeuo pipefail

RESOURCE_GROUP="rg-bootcamp-gitlab"
VMS=(vm-gitlab vm-runner vm-monitoring)
ACTION="${1:-status}"

case "$ACTION" in
  start|stop|status) ;;
  *)
    echo "Usage: $0 {start|stop|status}"
    exit 1
    ;;
esac

command -v az >/dev/null || {
  echo "Azure CLI is not installed."
  exit 1
}

az account show --output none || {
  echo "Sign in first: az login --use-device-code"
  exit 1
}

case "$ACTION" in
  start)
    for vm in "${VMS[@]}"; do
      echo "Starting: $vm"
      az vm start \
        --resource-group "$RESOURCE_GROUP" \
        --name "$vm" \
        --no-wait
    done
    echo "Start requests submitted. Check status shortly."
    ;;

  stop)
    echo "This deallocates all three project VMs."
    echo "Disks, VPN Gateway, NAT Gateway and Public IP charges remain."
    read -r -p "Type STOP to continue: " confirmation
    [[ "$confirmation" == "STOP" ]] || {
      echo "Cancelled."
      exit 0
    }

    for vm in "${VMS[@]}"; do
      echo "Deallocating: $vm"
      az vm deallocate \
        --resource-group "$RESOURCE_GROUP" \
        --name "$vm" \
        --no-wait
    done
    echo "Stop requests submitted. Check status shortly."
    ;;

  status)
    az vm list \
      --resource-group "$RESOURCE_GROUP" \
      --show-details \
      --query "[].{Name:name,State:powerState,PrivateIP:privateIps}" \
      --output table
    ;;
esac
