# Requirements Document

## Introduction

Este documento descreve os requisitos do módulo Terraform `networking` responsável por toda a infraestrutura de rede do projeto Moodle na AWS. O módulo provisiona a VPC, subnets públicas e privadas, Internet Gateway, tabelas de rotas e Security Groups necessários para hospedar a aplicação Moodle e seu banco de dados RDS PostgreSQL na região `us-east-1`, compatível com o AWS Academy Learner Lab.

O código já existe em `terraform/modules/networking/`. Os requisitos a seguir descrevem o comportamento esperado desse código e orientam revisão, validação e eventuais correções.

## Glossary

| Termo | Definição |
|---|---|
| **Módulo Networking** | Conjunto de arquivos Terraform em `terraform/modules/networking/` que define todos os recursos de rede. |
| **VPC** | Virtual Private Cloud — rede virtual isolada na AWS onde todos os recursos do projeto residem. |
| **Subnet Pública** | Subnet cujas instâncias recebem IP público e cujo tráfego de saída é roteado pelo Internet Gateway. |
| **Subnet Privada** | Subnet sem rota direta para a internet, usada para recursos internos como o RDS. |
| **Internet Gateway (IGW)** | Recurso AWS que permite comunicação entre a VPC e a internet. |
| **Tabela de Rotas Pública** | Tabela de rotas associada às subnets públicas com rota padrão (`0.0.0.0/0`) apontando para o IGW. |
| **Security Group da EC2 (SG App)** | Security group associado à instância EC2 que executa o Moodle. |
| **Security Group do RDS (SG DB)** | Security group associado à instância RDS PostgreSQL. |
| **CIDR SSH** | Endereço IP no formato `x.x.x.x/32` autorizado a conectar via SSH na EC2. |
| **Zona de Disponibilidade (AZ)** | Localização física isolada dentro da região `us-east-1`. |
| **AWS Academy Learner Lab** | Ambiente de laboratório da AWS com restrições de serviço; não suporta NAT Gateway. |
| **cidrsubnet** | Função Terraform que calcula blocos CIDR filhos a partir de um CIDR pai. |
| **project_name** | Variável Terraform usada como prefixo nos nomes de todos os recursos. |

## Requirements

### Requirement 1: VPC Principal

**User Story:** Como engenheiro de infraestrutura, preciso que o módulo crie uma VPC com CIDR `10.0.0.0/16` e com suporte a DNS, para que todos os recursos do projeto Moodle compartilhem uma rede isolada na AWS.

#### Acceptance Criteria

1.1 O **Módulo Networking** SHALL criar uma **VPC** com `cidr_block` igual ao valor da variável `vpc_cidr`, cujo padrão é `10.0.0.0/16`.

1.2 O **Módulo Networking** SHALL habilitar `enable_dns_support = true` e `enable_dns_hostnames = true` na **VPC**, para permitir resolução de nomes DNS internos.

1.3 O **Módulo Networking** SHALL aplicar a tag `Name` no formato `"${var.project_name}-vpc"` à **VPC**.

---

### Requirement 2: Subnets Públicas

**User Story:** Como engenheiro de infraestrutura, preciso de duas subnets públicas em AZs distintas de `us-east-1`, para que a EC2 tenha alta disponibilidade e acesso à internet.

#### Acceptance Criteria

2.1 O **Módulo Networking** SHALL criar exatamente duas **Subnets Públicas**, cada uma em uma **Zona de Disponibilidade** diferente, usando `data.aws_availability_zones.available`.

2.2 O **Módulo Networking** SHALL calcular os blocos CIDR das **Subnets Públicas** com `cidrsubnet(var.vpc_cidr, 8, count.index + 1)`, resultando em `10.0.1.0/24` e `10.0.2.0/24` para o CIDR padrão.

2.3 O **Módulo Networking** SHALL configurar `map_public_ip_on_launch = true` em cada **Subnet Pública**, para que instâncias lançadas nelas recebam um IP público automaticamente.

2.4 O **Módulo Networking** SHALL aplicar a tag `Name` no formato `"${var.project_name}-public-${count.index + 1}"` a cada **Subnet Pública**.

---

### Requirement 3: Subnets Privadas

**User Story:** Como engenheiro de infraestrutura, preciso de duas subnets privadas em AZs distintas, para que o RDS fique em uma rede sem acesso direto à internet.

#### Acceptance Criteria

3.1 O **Módulo Networking** SHALL criar exatamente duas **Subnets Privadas**, cada uma em uma **Zona de Disponibilidade** diferente, usando o mesmo data source das **Subnets Públicas**.

3.2 O **Módulo Networking** SHALL calcular os blocos CIDR das **Subnets Privadas** com `cidrsubnet(var.vpc_cidr, 8, count.index + 3)`, resultando em `10.0.3.0/24` e `10.0.4.0/24` para o CIDR padrão.

3.3 O **Módulo Networking** SHALL configurar `map_public_ip_on_launch = false` em cada **Subnet Privada**.

3.4 O **Módulo Networking** SHALL aplicar a tag `Name` no formato `"${var.project_name}-private-${count.index + 1}"` a cada **Subnet Privada**.

---

### Requirement 4: Internet Gateway e Tabela de Rotas Pública

**User Story:** Como engenheiro de infraestrutura, preciso de um Internet Gateway associado às subnets públicas, para que a EC2 e os usuários externos possam se comunicar pela internet.

#### Acceptance Criteria

4.1 O **Módulo Networking** SHALL criar um **Internet Gateway (IGW)** associado à **VPC** principal.

4.2 O **Módulo Networking** SHALL criar uma **Tabela de Rotas Pública** com uma rota padrão `0.0.0.0/0` apontando para o **Internet Gateway (IGW)**.

4.3 O **Módulo Networking** SHALL criar uma `aws_route_table_association` entre cada **Subnet Pública** e a **Tabela de Rotas Pública**, totalizando duas associações.

4.4 O **Módulo Networking** SHALL aplicar a tag `Name` no formato `"${var.project_name}-igw"` ao **Internet Gateway (IGW)** e `"${var.project_name}-public-rt"` à **Tabela de Rotas Pública**.

---

### Requirement 5: Security Group da EC2

**User Story:** Como engenheiro de infraestrutura, preciso que a EC2 aceite requisições HTTP na porta 80 de qualquer origem e SSH na porta 22 somente de um IP /32 específico, para equilibrar acessibilidade do Moodle com segurança de administração.

#### Acceptance Criteria

5.1 O **Módulo Networking** SHALL criar o **Security Group da EC2 (SG App)** associado à **VPC** principal.

5.2 O **Security Group da EC2 (SG App)** SHALL permitir tráfego TCP de entrada na porta 80 originado de `0.0.0.0/0`.

5.3 O **Security Group da EC2 (SG App)** SHALL permitir tráfego TCP de entrada na porta 22 originado exclusivamente do **CIDR SSH** fornecido pela variável `ssh_allowed_cidr`.

5.4 IF o valor de `ssh_allowed_cidr` não terminar com `/32`, THEN o **Módulo Networking** SHALL rejeitar a configuração com mensagem de erro antes de criar qualquer recurso.

5.5 O **Security Group da EC2 (SG App)** SHALL permitir todo tráfego de saída (`egress 0.0.0.0/0`), sem restrições de porta ou protocolo.

---

### Requirement 6: Security Group do RDS

**User Story:** Como engenheiro de infraestrutura, preciso que o RDS PostgreSQL aceite conexões na porta 5432 somente a partir do Security Group da EC2, para que o banco de dados não seja acessível diretamente pela internet.

#### Acceptance Criteria

6.1 O **Módulo Networking** SHALL criar o **Security Group do RDS (SG DB)** associado à **VPC** principal.

6.2 O **Security Group do RDS (SG DB)** SHALL permitir tráfego TCP de entrada na porta 5432 referenciando exclusivamente o **Security Group da EC2 (SG App)** como fonte (`security_groups`), sem qualquer `cidr_blocks`.

6.3 O **Security Group do RDS (SG DB)** SHALL não definir regras de `egress` explícitas, mantendo o comportamento padrão da AWS (todo tráfego de saída permitido implicitamente pelo RDS).

---

### Requirement 7: Outputs do Módulo

**User Story:** Como engenheiro de infraestrutura, preciso que o módulo exponha os IDs dos recursos criados, para que os módulos `compute` e `database` possam referenciá-los sem acoplamento direto.

#### Acceptance Criteria

7.1 O **Módulo Networking** SHALL exportar o output `vpc_id` com o ID da **VPC** principal.

7.2 O **Módulo Networking** SHALL exportar o output `public_subnet_ids` com a lista de IDs das duas **Subnets Públicas**.

7.3 O **Módulo Networking** SHALL exportar o output `private_subnet_ids` com a lista de IDs das duas **Subnets Privadas**.

7.4 O **Módulo Networking** SHALL exportar o output `app_security_group_id` com o ID do **Security Group da EC2 (SG App)**.

7.5 O **Módulo Networking** SHALL exportar o output `db_security_group_id` com o ID do **Security Group do RDS (SG DB)**.

---

### Requirement 8: Compatibilidade com AWS Academy Learner Lab

**User Story:** Como estudante usando o AWS Academy Learner Lab, preciso que a infraestrutura de rede funcione dentro das restrições do laboratório, para que o projeto possa ser provisionado sem erros de permissão.

#### Acceptance Criteria

8.1 O **Módulo Networking** SHALL ser projetado para operar na região `us-east-1` sem depender de NAT Gateway, Elastic IP ou outros serviços não suportados pelo **AWS Academy Learner Lab**.

8.2 WHILE a topologia de rede estiver definida, o **Módulo Networking** SHALL garantir que as **Subnets Privadas** sejam suficientes para o RDS sem exigir conectividade de saída à internet.

8.3 O **Módulo Networking** SHALL usar `data "aws_availability_zones"` para selecionar **Zonas de Disponibilidade** dinamicamente, sem hardcode de nomes de AZ específicos.
