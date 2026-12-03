variable "ubicacion" {
  description = "Región de Azure (Azure for Students solo permite algunas regiones)"
  type        = string
  default     = "northcentralus"
}

variable "prefijo" {
  description = "Prefijo para nombrar los recursos"
  type        = string
  default     = "gestor"
}

variable "tamano_vm" {
  description = "Tamaño de la VM (ARM64; la serie B x86 no está disponible en la suscripción)"
  type        = string
  default     = "Standard_B2ps_v2"
}

variable "usuario_admin" {
  description = "Usuario administrador de la VM"
  type        = string
  default     = "azureuser"
}

variable "ruta_llave_publica" {
  description = "Llave pública SSH para el acceso a la VM (la privada nunca se versiona)"
  type        = string
  default     = "~/.ssh/devops_azure.pub"
}

variable "puertos_publicos" {
  description = "Puertos de aplicación expuestos: frontend, API y Grafana"
  type        = map(number)
  default = {
    frontend = 8080
    api      = 8081
    grafana  = 3000
  }
}

variable "origen_ssh" {
  description = "Origen permitido para SSH. '*' porque el despliegue desde GitHub Actions entra desde IPs dinámicas; el acceso es solo con llave"
  type        = string
  default     = "*"
}

variable "hora_apagado" {
  description = "Hora de apagado automático diario (HHMM, hora del centro de México)"
  type        = string
  default     = "0300"
}

variable "presupuesto_mensual" {
  description = "Presupuesto mensual en USD para la alerta de costos"
  type        = number
  default     = 30
}

variable "etiquetas" {
  description = "Etiquetas comunes de los recursos"
  type        = map(string)
  default = {
    proyecto   = "circuito-devops-iac"
    materia    = "gestion-proceso-desarrollo-software"
    gestionado = "terraform"
  }
}
