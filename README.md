# Infraestructura · Circuito DevOps con IaC

Infraestructura como código del gestor de proyectos (microservicios [backend](https://github.com/Diegue83/microserviciobackend) y [frontend](https://github.com/Diegue83/microserviciofrontend)):
aprovisionamiento en **Azure con Terraform**, configuración y despliegue con **Ansible** y monitoreo con **Prometheus, Grafana y Loki**.

```
terraform/   Aprovisionamiento: grupo de recursos, VNet, NSG, IP pública, VM ARM64, auto-apagado, presupuesto
ansible/     Configuración: Docker Engine + despliegue del stack (roles docker y despliegue)
compose/     Stack de la aplicación: MariaDB + API + cliente web
monitoring/  Prometheus, node-exporter, cAdvisor, Loki, Promtail y Grafana (dashboards y alertas como código)
k6/          Prueba de carga
.github/workflows/infra.yml   fmt/validate de Terraform, Semgrep (SAST de IaC) y ejecución de Ansible
```

## Arquitectura

| Componente | Detalle |
|---|---|
| Nube | Azure for Students · North Central US |
| VM | `Standard_B2ps_v2` (2 vCPU ARM64, 8 GB), Ubuntu 24.04 LTS |
| Estado de Terraform | Azure Storage `tfstatediegue83714/tfstate/gestor.tfstate` (con bloqueo) |
| Imágenes | `ghcr.io/diegue83/microserviciobackend` y `ghcr.io/diegue83/microserviciofrontend` (arm64), publicadas por el CI de cada microservicio |
| Puertos públicos | 8080 frontend · 8081 API · 3000 Grafana · 22 SSH (solo con llave) |

## Reproducción

Requisitos: Terraform ≥ 1.9, Azure CLI con sesión iniciada (`az login`), llave SSH `~/.ssh/devops_azure(.pub)`.

```bash
# 1. Aprovisionar
cd terraform
terraform init
terraform plan -out tfplan
terraform apply tfplan
terraform output            # IP, FQDN y URLs

# 2. Configurar y desplegar (localmente o con el workflow "Infraestructura")
cd ../ansible
ansible-playbook site.yml --private-key ~/.ssh/devops_azure

# 3. Destruir al terminar
cd ../terraform && terraform destroy
```

Desarrollo local sin la nube:
```bash
cd compose
cp .env.example .env        # definir contraseñas propias
docker compose -f docker-compose.yml -f docker-compose.build.yml up -d --build
```

## Configuración segura

- **Sin secretos en el repositorio.**
  - `.env`, `*.tfstate` y las llaves están en `.gitignore`.
  - Las contraseñas de MariaDB y Grafana las genera Ansible **dentro de la VM** (`/opt/gestor/compose/.env`, modo 600) la primera vez y no salen de ahí.
- **GitHub Actions:** secreto `VM_SSH_KEY` (llave privada de despliegue) y variables `VM_HOST` y `VM_USER`.
- **SSH:** solo con llave (`disable_password_authentication = true`).
- **Contenedores:**
  - las apps corren con usuario sin privilegios y `no-new-privileges`;
  - MariaDB no expone puertos al exterior;
  - Grafana permite acceso anónimo **de solo lectura** (rol Viewer).
- **Acciones del workflow** fijadas por SHA de commit.

## Flujo de despliegue continuo

```
push (microservicio) → build + pruebas + JaCoCo → SonarCloud (Quality Gate) + Semgrep
   → imagen arm64 en GHCR (sha-xxxxxxx, latest) → deploy por SSH (compose pull/up) → health check
```
