# Design de Arquitetura — Moodle AWS

**Nome:** Carollini Godoy dos Santos Roque
**RA:** 3925000
**Disciplina:** DevOps
**Região AWS:** us-east-1

## Visão Geral

A solução tem como objetivo disponibilizar o Moodle em uma infraestrutura na AWS, utilizando Docker para a execução da aplicação e Terraform para o gerenciamento da infraestrutura como código.

A arquitetura utiliza uma VPC com duas subnets públicas e duas privadas, distribuídas em duas zonas de disponibilidade. A aplicação Moodle será executada em uma instância EC2 com Amazon Linux 2023, enquanto o banco de dados será disponibilizado pelo Amazon RDS com PostgreSQL 15.

A infraestrutura foi organizada em três módulos Terraform: networking, compute e database. Essa divisão facilita a manutenção, a reutilização e a organização dos recursos. A configuração foi validada pelo Terraform, com um plano de criação de 17 recursos.

## Diagrama de Arquitetura

![Diagrama de Arquitetura Moodle AWS](img/architecture-moodle.png)

O acesso externo ocorre pela Internet, passando pelo Internet Gateway e pela rede pública até a instância EC2. A aplicação Moodle se comunica com o RDS PostgreSQL pela porta 5432, utilizando a rede privada da VPC.

## Decisões de Design

| Componente | Escolha | Justificativa |
|---|---|---|
| Tipo de instância EC2 | t3.micro | Atende ao enunciado da prova e reduz os custos do ambiente acadêmico. |
| Engine do banco de dados | RDS PostgreSQL 15 | Mantém a compatibilidade com o banco utilizado no ambiente Docker local. |
| Classe da instância RDS | db.t3.micro | Configuração econômica para testes e atividades acadêmicas. |
| AMI da EC2 | Amazon Linux 2023 | Permite instalar o Docker utilizando o gerenciador de pacotes dnf. |
| Topologia de rede | 2 subnets públicas e 2 privadas | Separa a aplicação do banco de dados e atende à distribuição em duas zonas de disponibilidade. |
| Acesso IAM na EC2 | LabInstanceProfile | Utiliza o perfil existente no AWS Academy, sem criar novas permissões IAM. |
| Infraestrutura como código | Terraform | Permite reproduzir, validar e versionar a infraestrutura. |
| Execução da aplicação | Docker Compose | Padroniza a configuração e a inicialização do Moodle. |
| Armazenamento | gp3 criptografado | Oferece armazenamento persistente com proteção dos dados em repouso. |

## Componentes

### VPC

A VPC possui o nome `moodle-3925000-vpc`, com bloco CIDR `10.0.0.0/16`, localizada na região `us-east-1`.

O suporte a DNS e os nomes de host DNS estão habilitados para permitir a resolução dos endereços utilizados pela aplicação.

### Subnets

| Nome | Tipo | CIDR | Zona de disponibilidade | Finalidade |
|---|---|---|---|---|
| moodle-3925000-public-1 | Pública | 10.0.1.0/24 | us-east-1a | Instância EC2 |
| moodle-3925000-public-2 | Pública | 10.0.2.0/24 | us-east-1b | Expansão futura |
| moodle-3925000-private-1 | Privada | 10.0.3.0/24 | us-east-1a | DB Subnet Group |
| moodle-3925000-private-2 | Privada | 10.0.4.0/24 | us-east-1b | DB Subnet Group |

As subnets públicas permitem a atribuição de endereços IP públicos. As privadas não atribuem IPs públicos automaticamente e são destinadas ao banco de dados.

### Internet Gateway e Route Table

O Internet Gateway `moodle-3925000-igw` permite a comunicação da rede pública com a Internet.

A tabela de rotas `moodle-3925000-public-rt` possui uma rota com destino `0.0.0.0/0` direcionada ao Internet Gateway e está associada às duas subnets públicas.

### Security Group — EC2

O Security Group `moodle-app-sg` controla o tráfego da aplicação.

| Direção | Protocolo | Porta | Origem ou destino |
|---|---|---|---|
| Ingresso | TCP | 80 | 0.0.0.0/0 |
| Ingresso | TCP | 22 | IP autorizado com máscara /32 |
| Egresso | Todos | Todas | 0.0.0.0/0 |

A porta 80 permite o acesso HTTP ao Moodle. A porta 22 possui acesso restrito ao endereço IP autorizado.

### Security Group — RDS

O Security Group `moodle-db-sg` permite conexões TCP na porta 5432 exclusivamente a partir do Security Group da aplicação.

Essa configuração impede o acesso direto ao banco de dados pela Internet.

### Instância EC2

A instância `moodle-3925000-ec2` possui as seguintes configurações:

- Tipo: t3.micro.
- Sistema operacional: Amazon Linux 2023.
- Subnet: moodle-3925000-public-1.
- Armazenamento: 20 GB gp3 criptografado.
- Perfil IAM: LabInstanceProfile.
- Endereço IP público habilitado.
- IMDSv2 obrigatório.
- Key pair: não configurado nesta implementação.

O script `user_data.sh` foi desenvolvido para instalar o Docker Engine e o Docker Compose, configurar as variáveis de ambiente, preparar a aplicação e executar o comando `docker compose up -d --build`.

O script também inclui a instalação inicial do Moodle e a configuração da conexão com o RDS PostgreSQL. A execução efetiva do script depende do provisionamento da instância.

### RDS PostgreSQL

A instância `moodle-3925000-postgres` possui as seguintes configurações:

- Engine: PostgreSQL 15.
- Classe: db.t3.micro.
- Armazenamento: 20 GB gp3 criptografado.
- Porta: 5432.
- Banco de dados: moodle.
- Acesso público: desabilitado.
- Multi-AZ: desabilitado.
- Retenção de backups: 1 dia.
- DB Subnet Group: moodle-3925000-db-subnet-group.

O DB Subnet Group utiliza as duas subnets privadas, distribuídas em zonas de disponibilidade diferentes.

## Segurança

A arquitetura utiliza o isolamento de rede para proteger o banco de dados, mantendo o RDS em subnets privadas e sem acesso público.

Os Security Groups restringem o acesso ao PostgreSQL exclusivamente à aplicação Moodle. O acesso SSH é limitado a um endereço IP específico com máscara /32.

As credenciais são fornecidas por variáveis sensíveis do Terraform, evitando senhas fixas nos arquivos de código versionados. Os arquivos de ambiente e de estado devem permanecer fora do repositório.

O estado do Terraform e o user data da EC2 podem conter informações sensíveis e devem ter acesso restrito. A codificação Base64 não substitui a criptografia.

A instância utiliza o LabInstanceProfile disponibilizado pelo AWS Academy, sem a criação de novos usuários ou roles IAM.

O armazenamento da EC2 e do RDS utiliza criptografia. Em um ambiente de produção, também seria necessário configurar HTTPS e um serviço seguro de gerenciamento de segredos.

## Escalabilidade

A infraestrutura foi planejada para um ambiente acadêmico, utilizando uma única instância EC2 e uma instância RDS de pequeno porte. Apesar da distribuição das subnets em duas zonas de disponibilidade, a aplicação e o banco de dados não possuem alta disponibilidade nesta configuração.

Em produção, a solução poderia utilizar um Application Load Balancer, um Auto Scaling Group com instâncias distribuídas entre as subnets públicas ou privadas apropriadas e uma instância RDS Multi-AZ.

Também seria necessário utilizar armazenamento compartilhado para os arquivos do Moodle, como o Amazon EFS, além de mecanismos de monitoramento e gerenciamento de sessões.

Para implementar essas melhorias, os módulos Terraform precisariam receber novos recursos, variáveis de capacidade, configurações de balanceamento de carga e opções de alta disponibilidade.

## Custo Estimado

A estimativa foi realizada utilizando a AWS Pricing Calculator, considerando a região us-east-1, instâncias sob demanda e utilização contínua de 730 horas mensais.

| Serviço | Tipo/Configuração | Custo estimado (USD/mês) |
|---|---|---:|
| EC2 | t3.micro, On-Demand, 730h | US$ 7,59 |
| RDS PostgreSQL | db.t3.micro, Single-AZ, 20 GB gp3 | US$ 15,44 |
| Armazenamento EBS | 20 GB gp3 | US$ 1,60 |
| IPv4 público | 1 endereço em uso | US$ 3,65 |
| Transferência de dados | 10 GB/mês, considerando franquia disponível | US$ 0,00 |
| **Total estimado** | | **US$ 28,28** |

- Custo inicial: US$ 0,00.
- Custo mensal: US$ 28,28.
- Custo anual: US$ 339,36.
- Data da estimativa: 05/12/2026.

Referência: [Estimativa do projeto Moodle — AWS Pricing Calculator](https://calculator.aws/#/estimate?id=7f25cabf27b202507396425120ed98c050fad4ff).

Os valores representam uma estimativa de utilização contínua. A transferência de dados foi considerada uma hipótese de uso dentro da franquia disponível, não um item calculado separadamente. Os custos reais podem variar conforme a utilização dos recursos.

A tabela de rotas privada `moodle-3925000-private-rt` está associada explicitamente às duas subnets privadas. Ela mantém apenas a rota local da VPC, sem rota direta para a Internet.

Essa melhoria foi identificada durante a revisão estática realizada com o Kiro e implementada para reforçar o isolamento de rede do RDS.

As subnets privadas possuem uma tabela de rotas exclusiva, gerenciada pelo Terraform, evitando a dependência da tabela de rotas principal da VPC.