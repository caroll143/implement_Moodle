# Moodle Docker AWS Challenge

Projeto desenvolvido para a prova prática do segundo bimestre de DevOps — UNIFAAT 2026.2.

O projeto utiliza Docker, Terraform, AWS Academy Learner Lab e GitHub Actions para configurar uma infraestrutura de hospedagem do Moodle com PostgreSQL.

## Pré-requisitos

- Docker Engine 24+ e Docker Compose v2.
- Terraform 1.5+.
- AWS CLI 2.x.
- Git 2.x.
- Python 3.8+.
- Conta AWS Academy Learner Lab.

## Estrutura do projeto

```text
implement_Moodle/
├── .github/workflows/
├── .kiro/specs/networking/
├── docker/
├── docs/
├── screenshots/
├── scripts/
├── terraform/
│   ├── modules/
│   │   ├── networking/
│   │   ├── compute/
│   │   └── database/
│   ├── main.tf
│   ├── variables.tf
│   ├── outputs.tf
│   └── versions.tf
└── tests/
```

## Ambiente Docker local

A configuração local utiliza Moodle e PostgreSQL 15.

No PowerShell, execute:

```powershell
cd docker
Copy-Item .env.example .env
```

Edite o arquivo `.env` e configure as credenciais do banco de dados e do Moodle. Não envie esse arquivo ao GitHub.

```powershell
docker compose up -d --build
docker compose ps
```

Acesse o Moodle em:

http://localhost:8080

Para consultar os logs:

```powershell
docker compose logs -f moodle
```

Para encerrar os containers:

```powershell
docker compose down
```

## Infraestrutura AWS com Terraform

A infraestrutura utiliza a região `us-east-1` e está organizada em três módulos.

### Networking

- VPC com CIDR 10.0.0.0/16.
- Duas subnets públicas em zonas de disponibilidade distintas.
- Duas subnets privadas em zonas de disponibilidade distintas.
- Internet Gateway.
- Tabela de rotas pública.
- Tabela de rotas privada exclusiva.
- Security Group da aplicação com HTTP na porta 80 e SSH na porta 22 restrito ao IP autorizado.
- Security Group do banco com acesso PostgreSQL na porta 5432 exclusivamente a partir do Security Group da aplicação.

### Compute

- Instância EC2 t3.micro.
- Amazon Linux 2023.
- IAM Instance Profile LabInstanceProfile.
- Volume EBS criptografado.
- Configuração do Docker e Docker Compose por meio do script user_data.sh.
- Inicialização automatizada do Moodle prevista no script de configuração.

### Database

- Amazon RDS PostgreSQL 15.
- Instância db.t3.micro.
- Armazenamento de 20 GB criptografado.
- DB Subnet Group distribuído em duas zonas de disponibilidade.
- Banco de dados sem acesso público.

## Configuração das credenciais AWS

Inicie o AWS Academy Learner Lab e configure as credenciais temporárias conforme o documento [AWS Learn Lab Setup](docs/aws-learn-lab-setup.md).

As credenciais devem incluir Access Key, Secret Access Key e Session Token.

Verifique a autenticação:

```powershell
aws sts get-caller-identity
```

## Execução do Terraform

A partir da raiz do projeto:

```powershell
cd terraform
terraform init
terraform fmt -check -recursive
terraform validate
```

Configure as variáveis obrigatórias no PowerShell:

```powershell
$ip = (Invoke-RestMethod "https://checkip.amazonaws.com").Trim()
$env:TF_VAR_ssh_allowed_cidr = "$ip/32"

$env:TF_VAR_db_password = [System.Net.NetworkCredential]::new("", (Read-Host "Senha do banco" -AsSecureString)).Password

$env:TF_VAR_moodle_password = [System.Net.NetworkCredential]::new("", (Read-Host "Senha do Moodle" -AsSecureString)).Password
```

Gere o plano:

```powershell
terraform plan -input=false
```

Resultado obtido na validação:

```text
Plan: 17 to add, 0 to change, 0 to destroy.
```

### Provisionamento

Caso seja necessário provisionar a infraestrutura, execute:

```powershell
terraform apply
```

Após a conclusão do provisionamento e da configuração da aplicação, obtenha a URL pública:

```powershell
terraform output -raw moodle_url
```

A criação dos recursos pode gerar custos na AWS.

Para remover a infraestrutura provisionada:

```powershell
terraform destroy
```

## CI/CD com GitHub Actions

O workflow `terraform-plan.yml` foi implementado para executar a validação e o planejamento da infraestrutura em Pull Requests.

Os seguintes Secrets são utilizados:

- AWS_ACCESS_KEY_ID
- AWS_SECRET_ACCESS_KEY
- AWS_SESSION_TOKEN
- TF_DB_PASSWORD
- TF_MOODLE_PASSWORD
- TF_SSH_ALLOWED_CIDR

As credenciais temporárias do AWS Academy devem ser renovadas quando expirarem.

## Utilização do Kiro

O Kiro foi utilizado para elaborar a especificação do módulo networking, executar uma tarefa e realizar uma revisão estática da infraestrutura.

Os arquivos estão disponíveis em [.kiro/specs/networking/](.kiro/specs/networking/).

A revisão identificou uma oportunidade de melhoria no isolamento das subnets privadas. Foi adicionada uma tabela de rotas privada exclusiva, com associações explícitas às duas subnets.

## Documentação da arquitetura

- [Desenho técnico da arquitetura](docs/architecture-design.md)
- [Diagrama da infraestrutura](docs/img/architecture-moodle.png)
- [Configuração do AWS Learn Lab](docs/aws-learn-lab-setup.md)
- [Boas práticas de segurança](docs/security-practices.md)

O custo mensal estimado da infraestrutura é de US$ 28,28, conforme a configuração realizada no AWS Pricing Calculator.

## Testes

A partir da raiz do projeto:

```powershell
python -m pip install pytest hypothesis pyyaml
cd tests
python -m pytest -v
```
- Pytest: 64 testes aprovados, sem falhas.

## Evidências

As evidências estão armazenadas no diretório [screenshots](screenshots/).

## Segurança

As credenciais, arquivos de estado do Terraform e arquivos de configuração contendo senhas não devem ser enviados ao GitHub.

O projeto utiliza isolamento de rede, Security Groups, criptografia de armazenamento e credenciais temporárias do AWS Academy.

## Status da validação

Moodle e PostgreSQL instalados e funcionando localmente com Docker.

Terraform Format e Terraform Validate executados com sucesso.

Terraform Plan validado com 17 recursos previstos para criação, nenhuma alteração e nenhuma destruição.

Documentação e diagrama da arquitetura concluídos.

Kiro Spec, tarefa e Workflow concluídos.

Pytest: 64 testes aprovados.

GitHub Actions: Terraform Plan, Terraform Validate e Docker Lint aprovados.

Publicação automática do Terraform Plan no Pull Request confirmada.

Todas as evidências estão disponíveis no diretório screenshots/.

O provisionamento efetivo da infraestrutura na AWS não foi realizado.
## Identificação

**Aluna:** Carollini Godoy dos Santos Roque
**RA:** 3925000
**Disciplina:** DevOps
**Instituição:** UNIFAAT
**Semestre:** 2026.2