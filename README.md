# TechUStart — Infraestructura Azure con Terraform

Tarea individual: Script de Terraform 15% P2.

Autor: Paúl Alejandro Larrea Aguilar.

## Arquitectura

Internet → IP pública estática → NSG (solo TCP/80) → NIC → VM Ubuntu 22.04 LTS → Apache.

La red virtual usa 10.0.0.0/16 y la subred 10.0.1.0/24. El grupo de seguridad está asociado a la NIC. Se configura autenticación SSH por clave pública sin abrir el puerto 22. No se almacena ninguna contraseña ni clave privada en el repositorio.

## Archivos

- main.tf: configuración de Terraform, proveedor AzureRM 4.x, recursos y output.
- variables.tf: región eastus y tamaño Standard_B1s.
- scripts/install-apache.sh: instalación automática de Apache y página de prueba mediante custom_data en Base64.
- .gitignore: exclusión de estado, planes y archivos sensibles.

Terraform utiliza HCL (.tf), no YAML. No se necesita Kubernetes, Docker ni una VM local.

## 1. Requisitos locales

Git, Terraform >= 1.5 y < 2.0, Azure CLI, cliente OpenSSH y una suscripción activa de Azure con permisos para crear los recursos.

Instalación oficial:
- Terraform: https://developer.hashicorp.com/terraform/install
- Azure CLI: https://learn.microsoft.com/cli/azure/install-azure-cli-linux
- Portal: https://portal.azure.com/

## 2. Clonar el repositorio

```bash
git clone https://github.com/ElPaul593/Terraform.git
cd Terraform
terraform version
az version
```

## 3. Autenticación y clave SSH

```bash
az login
az account list --output table
export ARM_SUBSCRIPTION_ID="$(az account show --query id -o tsv)"
mkdir -p ~/.ssh
test -f ~/.ssh/techustart.pub || ssh-keygen -t rsa -b 3072 -f ~/.ssh/techustart -N ""
```

Si hay varias suscripciones, seleccionar la adecuada con az account set --subscription ID antes de exportar ARM_SUBSCRIPTION_ID. No publicar la clave privada.

## 4. Validar y desplegar

```bash
terraform init
terraform fmt -check
terraform validate
terraform plan -out=deploy.tfplan
terraform apply deploy.tfplan
```

AzureRM está limitado a la rama 4.x mediante ~> 4.0. Terraform genera .terraform.lock.hcl al ejecutar init; conservarlo y añadirlo a Git para fijar exactamente la versión resuelta. No usar init -upgrade sin revisar los cambios. La imagen latest se limita a Ubuntu 22.04, pero no fija un build específico.

## 5. Verificar Apache

```bash
terraform output
IP=$(terraform output -raw public_ip)
echo "http://$IP"
curl -I --retry 20 --retry-connrefused --retry-delay 10 --max-time 10 "http://$IP"
```

Abrir la URL en el navegador usando HTTP. cloud-init puede tardar después de que Terraform termine. En caso de problemas, revisar el estado del agente desde el portal y la salida de Azure Run Command (sin abrir SSH):
```bash
az vm run-command invoke -g rg-techustart-dev -n vm-techustart --command-id RunShellScript --scripts "cloud-init status --long; systemctl status apache2 --no-pager"
```

## 6. Eliminar recursos al finalizar

```bash
terraform destroy
```

Confirmar escribiendo yes. La VM, disco e IP pueden generar costes; Standard_B1s no garantiza gratuidad. Conservar el estado local hasta completar la destrucción. Verificar en el portal que el grupo ha desaparecido.

## Guion para video (máximo 5 minutos)

Preparar antes de grabar: instalar herramientas, iniciar sesión, crear clave, inicializar, validar y ejecutar el plan. Si el despliegue tarda más de lo permitido, grabar la ejecución y recortar la espera si las reglas de la tarea lo permiten, o mostrar el despliegue ya completado y explicar el comando.

- 0:00–0:30: presentar objetivo y repositorio.
- 0:30–1:30: mostrar variables.tf y main.tf, proveedor, red y regla HTTP.
- 1:30–2:15: mostrar VM, clave SSH, script Apache y Base64.
- 2:15–3:15: mostrar terraform validate, plan/apply y output real.
- 3:15–4:30: abrir IP pública, mostrar página y VM/NSG en Azure.
- 4:30–5:00: explicar eliminación de recursos y cierre.
