# Terraform: S3 Static Website + API Gateway MOCK

Este proyecto crea una arquitectura publica con Terraform:

- Sitio web estatico en S3 con acceso publico
- API Gateway REST con metodo `GET` mockeado
- Integracion del endpoint de API en el `index.html`
- Rol IAM para API Gateway con logs en CloudWatch (opcional segun permisos)

## Requisitos

- Terraform >= 1.6
- Credenciales AWS con permisos para S3 y API Gateway
- Si habilitas logging en API Gateway: permisos IAM y CloudWatch Logs

## Uso

1. Inicializar:

```bash
terraform init
```

2. Revisar plan:

```bash
terraform plan
```

3. Aplicar:

```bash
terraform apply
```

4. Ver salidas:

- `website_url`
- `api_mock_url`
- `s3_bucket_name`
- `apigw_cloudwatch_role_arn`

## Variables opcionales

- `aws_region` (default: `us-east-1`)
- `my_website_domain_s3` (default: `public-static-site`)
- `environment` (default: `dev`)
- `bucket_name` (default: vacio, se genera automaticamente)
- `enable_resource_tags` (default: `false`)
- `enable_apigw_cloudwatch_logs` (default: `false`)
- `existing_apigw_cloudwatch_role_arn` (default: vacio)

Ejemplo:

```bash
terraform apply -var="aws_region=us-east-1" -var="my_website_domain_s3=demo-s3-api" -var="environment=prod"
```

### Modo con permisos restringidos (recomendado para tu usuario actual)

Este modo evita crear rol IAM, log group y tags:

```bash
terraform apply \
	-var="bucket_name=arias-static-site-bucket-402270144857" \
	-var="enable_resource_tags=false" \
	-var="enable_apigw_cloudwatch_logs=false"
```

### Modo completo (con rol y logs)

Solo si tu usuario tiene permisos IAM/CloudWatch:

```bash
terraform apply \
	-var="enable_resource_tags=true" \
	-var="enable_apigw_cloudwatch_logs=true"
```

## Limpieza

```bash
terraform destroy
```
