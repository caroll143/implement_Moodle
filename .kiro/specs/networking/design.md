# Design Document

## Overview

O módulo Terraform `networking` provisiona toda a camada de rede do projeto Moodle na AWS. Ele cria uma VPC isolada, subnets públicas e privadas distribuídas em duas Zonas de Disponibilidade, o Internet Gateway com suas tabelas de rotas e dois Security Groups — um para a EC2 (SG App) e outro para o RDS PostgreSQL (SG DB).

O design prioriza:
- **Segurança mínima necessária**: SSH restrito a um único IP /32; porta 5432 acessível somente pelo SG App.
- **Compatibilidade com o AWS Academy Learner Lab**: sem NAT Gateway, sem Elastic IP, sem serviços que exigem permissões avançadas.
- **Reutilização e parametrização**: todos os nomes derivam de `project_name`; CIDRs calculados com `cidrsubnet`.

---

## Decisões de Projeto

| Decisão | Escolha | Justificativa |
|---|---|---|
| Sem NAT Gateway | Subnets privadas sem rota de saída | AWS Academy não permite criação de EIP/NAT |
| `count = 2` para subnets | Duas AZs via data source | Resiliência; evita hardcode de nomes de AZ |
| `cidrsubnet(..., 8, N)` | /24 por subnet | Simples de auditar; 254 hosts por subnet |
| SSH em /32 validado no root | `validation` block em `variables.tf` | Falha rápida antes de qualquer `plan` |
| SG DB sem egress explícito | Comportamento padrão da AWS | RDS não inicia conexões; regra desnecessária |

---

## Architecture

```mermaid
graph TD
    Internet["Internet"] -->|porta 80| IGW["Internet Gateway\n(moodle-igw)"]
    IGW --> RT["Route Table Pública\n0.0.0.0/0 → IGW"]
    RT --> PUB1["Subnet Pública 1\n10.0.1.0/24 — AZ-a"]
    RT --> PUB2["Subnet Pública 2\n10.0.2.0/24 — AZ-b"]
    PUB1 --> SG_APP["SG App\nHTTP :80 (0.0.0.0/0)\nSSH :22 (IP/32)"]
    PUB2 --> SG_APP

    SG_APP -->|porta 5432| SG_DB["SG DB\nPostgreSQL :5432\n(source: SG App)"]
    SG_DB --> PRIV1["Subnet Privada 1\n10.0.3.0/24 — AZ-a"]
    SG_DB --> PRIV2["Subnet Privada 2\n10.0.4.0/24 — AZ-b"]

    VPC["VPC 10.0.0.0/16\nenable_dns_support = true\nenable_dns_hostnames = true"] -.contém.-> PUB1
    VPC -.contém.-> PUB2
    VPC -.contém.-> PRIV1
    VPC -.contém.-> PRIV2
```

---

## Components and Interfaces

### 1. VPC (`aws_vpc.main`)
- CIDR: valor de `var.vpc_cidr` (padrão `10.0.0.0/16`)
- DNS support e hostnames habilitados
- Tag: `${var.project_name}-vpc`

### 2. Data Source (`data.aws_availability_zones.available`)
- Filtra AZs com `state = "available"` na região configurada no provider (`us-east-1`)
- Usado por subnets públicas e privadas para selecionar `names[0]` e `names[1]`

### 3. Subnets Públicas (`aws_subnet.public[0..1]`)
- CIDRs: `10.0.1.0/24`, `10.0.2.0/24`
- `map_public_ip_on_launch = true`
- AZs: `available.names[0]`, `available.names[1]`

### 4. Subnets Privadas (`aws_subnet.private[0..1]`)
- CIDRs: `10.0.3.0/24`, `10.0.4.0/24`
- `map_public_ip_on_launch = false`
- AZs: mesmas dos índices correspondentes

### 5. Internet Gateway (`aws_internet_gateway.main`)
- Associado à VPC principal
- Tag: `${var.project_name}-igw`

### 6. Route Table Pública (`aws_route_table.public`)
- Rota: `0.0.0.0/0 → aws_internet_gateway.main.id`
- Tag: `${var.project_name}-public-rt`
- Associada a `aws_subnet.public[0]` e `aws_subnet.public[1]` via `aws_route_table_association.public[0..1]`

### 7. Security Group da EC2 — SG App (`aws_security_group.app`)
- Ingress TCP 80: `cidr_blocks = ["0.0.0.0/0"]`
- Ingress TCP 22: `cidr_blocks = [var.ssh_allowed_cidr]`
- Egress: protocolo `-1`, portas `0-0`, `cidr_blocks = ["0.0.0.0/0"]`

### 8. Security Group do RDS — SG DB (`aws_security_group.db`)
- Ingress TCP 5432: `security_groups = [aws_security_group.app.id]`
- Sem egress explícito

### 9. Variáveis de Entrada

| Variável | Tipo | Padrão | Obrigatória | Validação |
|---|---|---|---|---|
| `project_name` | `string` | `"moodle"` | Não | — |
| `vpc_cidr` | `string` | `"10.0.0.0/16"` | Não | — |
| `ssh_allowed_cidr` | `string` | — | **Sim** | Deve terminar com `/32` |

### 10. Outputs

| Output | Descrição | Usado por |
|---|---|---|
| `vpc_id` | ID da VPC | `database`, `compute` (indireto) |
| `public_subnet_ids` | Lista de 2 IDs de subnets públicas | `compute` |
| `private_subnet_ids` | Lista de 2 IDs de subnets privadas | `database` |
| `app_security_group_id` | ID do SG App | `compute` |
| `db_security_group_id` | ID do SG DB | `database` |

---

## Data Models

Não há estado local ou banco de dados gerenciado por este módulo. O estado da infraestrutura é mantido pelo Terraform state backend.

Mapeamento de CIDR por recurso (com `vpc_cidr = "10.0.0.0/16"`):

```
VPC:              10.0.0.0/16
Subnet pública 1: 10.0.1.0/24  (cidrsubnet("10.0.0.0/16", 8, 1))
Subnet pública 2: 10.0.2.0/24  (cidrsubnet("10.0.0.0/16", 8, 2))
Subnet privada 1: 10.0.3.0/24  (cidrsubnet("10.0.0.0/16", 8, 3))
Subnet privada 2: 10.0.4.0/24  (cidrsubnet("10.0.0.0/16", 8, 4))
```

---

## Error Handling

| Situação | Comportamento esperado |
|---|---|
| `ssh_allowed_cidr` sem `/32` | `terraform validate` falha com: *"Informe seu IP publico com /32."* |
| AZ indisponível | `data.aws_availability_zones` só retorna AZs com `state = "available"`; falha limpa na fase `plan` se menos de 2 AZs estiverem disponíveis |
| `vpc_cidr` inválido | Terraform rejeita na fase `plan` ao tentar calcular `cidrsubnet` |
| Recursos AWS sem permissão | `terraform plan` ou `apply` falha com erro de permissão da AWS; este módulo não gerencia IAM |

---

## Testing Strategy

Este módulo é infraestrutura como código (IaC). Os testes adequados são:

### Validação Estática (sem deploy)
- `terraform validate`: verifica sintaxe e referências internas do HCL
- `terraform fmt --check`: verifica formatação
- `terraform plan` com variáveis de exemplo: valida que o grafo de dependências é consistente

### Revisão Manual
- Verificar que nenhum secret ou credencial está embutido nos arquivos `.tf`
- Confirmar que `ssh_allowed_cidr` não aceita CIDR mais amplo que `/32`
- Confirmar que o SG DB não possui `cidr_blocks` em nenhuma regra de ingress

### Testes Automatizados com pytest (já existentes)
- `tests/test_compose_no_hardcoded_creds.py`: verifica ausência de credenciais hardcoded
- `tests/test_terraform_module_structure.py`: verifica estrutura dos módulos Terraform

### Testes de Integração (pós-deploy, opcional)
- Confirmar no console AWS que as subnets públicas possuem rota para IGW
- Confirmar que tentativa de conexão SSH de IP não autorizado é bloqueada
- Confirmar que tentativa de conexão à porta 5432 de fora do SG App é bloqueada

---

## Correctness Properties

Este módulo é infraestrutura como código Terraform (IaC). Os comportamentos provisionados são configurações declarativas verificadas por `terraform validate` e `terraform plan`, não por lógica algorítmica passível de property-based testing.

As propriedades de correção são garantidas pelas seguintes checagens estáticas:

### Property 1: Isolamento de CIDR entre subnets

As quatro subnets resultam em blocos /24 não sobrepostos dentro do /16 da VPC — verificável por inspeção dos índices `1, 2, 3, 4` passados a `cidrsubnet`. Para qualquer `vpc_cidr` válido, as subnets não se sobrepõem.

**Validates: Requirements 2.2, 3.2**

### Property 2: Restrição de SSH a /32

A validação em `variables.tf` garante que `ssh_allowed_cidr` sempre termine em `/32`, bloqueando qualquer CIDR mais amplo em tempo de `plan`. Nenhum valor de `ssh_allowed_cidr` mais largo que /32 pode produzir um plano válido.

**Validates: Requirements 5.4**

### Property 3: Isolamento do banco de dados

O SG DB declara apenas `security_groups = [aws_security_group.app.id]` em ingress, sem `cidr_blocks`. Isso impede acesso direto da internet à porta 5432, verificável por leitura estática do `main.tf`.

**Validates: Requirements 6.2**



| Componente / Regra | Requisito |
|---|---|
| `aws_vpc.main` com CIDR e DNS | Requisitos 1.1, 1.2, 1.3 |
| `aws_subnet.public` (count=2, map_public_ip, tags) | Requisitos 2.1, 2.2, 2.3, 2.4 |
| `aws_subnet.private` (count=2, sem IP público, tags) | Requisitos 3.1, 3.2, 3.3, 3.4 |
| `aws_internet_gateway.main` + `aws_route_table.public` + associações | Requisitos 4.1, 4.2, 4.3, 4.4 |
| `aws_security_group.app` (ingress 80, 22, egress) | Requisitos 5.1, 5.2, 5.3, 5.4, 5.5 |
| `aws_security_group.db` (ingress 5432 source SG App) | Requisitos 6.1, 6.2, 6.3 |
| `outputs.tf` (5 outputs) | Requisitos 7.1, 7.2, 7.3, 7.4, 7.5 |
| Sem NAT/EIP; `data.aws_availability_zones` | Requisitos 8.1, 8.2, 8.3 |
