# Implementation Plan

## Overview

Este plano organiza as tarefas de revisão, validação e, se necessário, correção do módulo Terraform `networking` já existente em `terraform/modules/networking/`. Nenhuma tarefa requer `terraform apply`, `git commit` ou `git push`.

## Tasks

- [ ] 1. Revisar a estrutura de arquivos do módulo networking

  Verificar que os três arquivos obrigatórios existem e seguem a convenção de módulos Terraform: `main.tf`, `variables.tf` e `outputs.tf`.

  - [x] 1.1 Confirmar presença de `main.tf`, `variables.tf` e `outputs.tf` em `terraform/modules/networking/`

    _Requirements: 1.1, 2.1, 3.1, 4.1, 5.1, 6.1, 7.1_

  - [ ] 1.2 Verificar que não há arquivos `.tf` extras com recursos duplicados ou conflitantes

    _Requirements: 1.1_

- [ ] 2. Validar a VPC e configurações de DNS

  Confirmar que `aws_vpc.main` define CIDR, DNS support, DNS hostnames e tag Name corretamente.

  - [ ] 2.1 Verificar que `cidr_block = var.vpc_cidr` e que o valor padrão da variável é `"10.0.0.0/16"`

    _Requirements: 1.1_

  - [ ] 2.2 Verificar que `enable_dns_support = true` e `enable_dns_hostnames = true` estão presentes

    _Requirements: 1.2_

  - [ ] 2.3 Verificar que a tag `Name` usa o formato `"${var.project_name}-vpc"`

    _Requirements: 1.3_

- [ ] 3. Validar as subnets públicas

  Confirmar que `aws_subnet.public` cria exatamente dois recursos com os CIDRs e configurações corretas.

  - [ ] 3.1 Verificar que `count = 2` e que `availability_zone` referencia `data.aws_availability_zones.available.names[count.index]`

    _Requirements: 2.1, 8.3_

  - [ ] 3.2 Verificar que `cidr_block = cidrsubnet(var.vpc_cidr, 8, count.index + 1)` produz `10.0.1.0/24` e `10.0.2.0/24`

    _Requirements: 2.2_

  - [ ] 3.3 Verificar que `map_public_ip_on_launch = true`

    _Requirements: 2.3_

  - [ ] 3.4 Verificar que a tag `Name` usa o formato `"${var.project_name}-public-${count.index + 1}"`

    _Requirements: 2.4_

- [ ] 4. Validar as subnets privadas

  Confirmar que `aws_subnet.private` cria exatamente dois recursos sem IP público e com CIDRs distintos das públicas.

  - [ ] 4.1 Verificar que `count = 2` e que `availability_zone` referencia o mesmo data source

    _Requirements: 3.1, 8.3_

  - [ ] 4.2 Verificar que `cidr_block = cidrsubnet(var.vpc_cidr, 8, count.index + 3)` produz `10.0.3.0/24` e `10.0.4.0/24`

    _Requirements: 3.2_

  - [ ] 4.3 Verificar que `map_public_ip_on_launch = false`

    _Requirements: 3.3_

  - [ ] 4.4 Verificar que a tag `Name` usa o formato `"${var.project_name}-private-${count.index + 1}"`

    _Requirements: 3.4_

- [ ] 5. Validar o Internet Gateway e a tabela de rotas pública

  Confirmar que o IGW está conectado à VPC e que a rota padrão está corretamente associada às subnets públicas.

  - [ ] 5.1 Verificar que `aws_internet_gateway.main` está associado à `aws_vpc.main.id` e tem tag `"${var.project_name}-igw"`

    _Requirements: 4.1, 4.4_

  - [ ] 5.2 Verificar que `aws_route_table.public` contém a rota `cidr_block = "0.0.0.0/0"` apontando para o IGW e tem tag `"${var.project_name}-public-rt"`

    _Requirements: 4.2, 4.4_

  - [ ] 5.3 Verificar que `aws_route_table_association.public` tem `count = 2` e associa cada subnet pública à tabela de rotas

    _Requirements: 4.3_

- [ ] 6. Validar o Security Group da EC2 (SG App)

  Confirmar que as regras de ingress e egress do SG App estão corretas e que a variável `ssh_allowed_cidr` tem validação /32.

  - [ ] 6.1 Verificar que `aws_security_group.app` está associado à VPC e tem `name = "moodle-app-sg"`

    _Requirements: 5.1_

  - [ ] 6.2 Verificar que existe regra `ingress` para TCP porta 80 com `cidr_blocks = ["0.0.0.0/0"]`

    _Requirements: 5.2_

  - [ ] 6.3 Verificar que existe regra `ingress` para TCP porta 22 com `cidr_blocks = [var.ssh_allowed_cidr]`

    _Requirements: 5.3_

  - [ ] 6.4 Verificar que `variables.tf` no módulo raiz contém bloco `validation` em `ssh_allowed_cidr` que rejeita valores sem `/32`

    _Requirements: 5.4_

  - [ ] 6.5 Verificar que existe regra `egress` com protocolo `-1` e `cidr_blocks = ["0.0.0.0/0"]`

    _Requirements: 5.5_

- [ ] 7. Validar o Security Group do RDS (SG DB)

  Confirmar que a porta 5432 é acessível somente pelo SG App e que não há exposição direta à internet.

  - [ ] 7.1 Verificar que existe regra `ingress` para TCP porta 5432 usando `security_groups = [aws_security_group.app.id]`

    _Requirements: 6.1, 6.2_

  - [ ] 7.2 Verificar que a regra de ingress do SG DB **não** contém `cidr_blocks` de nenhum tipo

    _Requirements: 6.2_

  - [ ] 7.3 Verificar que o SG DB não possui regras de `egress` explícitas

    _Requirements: 6.3_

- [ ] 8. Validar os outputs do módulo

  Confirmar que todos os cinco outputs estão presentes e referenciam os recursos corretos.

  - [ ] 8.1 Verificar output `vpc_id` referenciando `aws_vpc.main.id`

    _Requirements: 7.1_

  - [ ] 8.2 Verificar output `public_subnet_ids` referenciando `aws_subnet.public[*].id`

    _Requirements: 7.2_

  - [ ] 8.3 Verificar output `private_subnet_ids` referenciando `aws_subnet.private[*].id`

    _Requirements: 7.3_

  - [ ] 8.4 Verificar output `app_security_group_id` referenciando `aws_security_group.app.id`

    _Requirements: 7.4_

  - [ ] 8.5 Verificar output `db_security_group_id` referenciando `aws_security_group.db.id`

    _Requirements: 7.5_

- [ ] 9. Verificar compatibilidade com AWS Academy Learner Lab

  Confirmar que o módulo não usa recursos bloqueados pelo laboratório.

  - [ ] 9.1 Confirmar ausência de `aws_nat_gateway`, `aws_eip` e `aws_vpc_endpoint` em todos os arquivos `.tf` do módulo

    _Requirements: 8.1_

  - [ ] 9.2 Confirmar que `data "aws_availability_zones"` usa `state = "available"` sem hardcode de nomes de AZ

    _Requirements: 8.3_

  - [ ] 9.3 Confirmar que nenhuma subnet privada possui rota de saída para a internet

    _Requirements: 8.2_

- [ ] 10. Executar validação estática com Terraform

  Rodar as ferramentas de validação sem fazer deploy.

  - [ ] 10.1 Executar `terraform fmt --check` na pasta `terraform/modules/networking/` e corrigir qualquer problema de formatação

    _Requirements: 1.1, 1.2, 1.3_

  - [ ] 10.2 Executar `terraform validate` na pasta `terraform/` para verificar sintaxe e referências entre módulos

    _Requirements: 1.1, 2.1, 3.1, 4.1, 5.1, 6.1, 7.1_

- [ ] 11. Executar testes automatizados existentes

  Rodar a suíte de testes pytest do projeto para garantir que o módulo não quebrou nenhuma verificação já existente.

  - [ ] 11.1 Executar `pytest tests/test_terraform_module_structure.py` e verificar que todos os testes passam

    _Requirements: 1.1_

  - [ ] 11.2 Executar `pytest tests/test_compose_no_hardcoded_creds.py` e verificar ausência de credenciais embutidas

    _Requirements: 5.4_

  - [ ] 11.3 Adicionar teste pytest em `tests/` que verifique que nenhuma regra de ingress do SG DB usa `cidr_blocks` (opcional)

    _Requirements: 6.2_

- [ ] 12. Revisar e atualizar a documentação

  Garantir que a documentação reflete a implementação atual do módulo.

  - [ ] 12.1 Verificar que `docs/architecture.md` ou `docs/architecture-design.md` descreve o módulo networking com os CIDRs corretos

    _Requirements: 1.1, 2.1, 3.1_

  - [ ] 12.2 Atualizar o diagrama em `docs/img/` se necessário para refletir as duas AZs e os dois Security Groups (opcional)

    _Requirements: 2.1, 3.1, 5.1, 6.1_

## Notes

- Nenhuma tarefa deste plano requer `terraform apply`, `git commit`, `git push` ou acesso a credenciais AWS.
- As tarefas marcadas com `*` são opcionais (nice-to-have) e não bloqueiam a conclusão do spec.
- A ordem das ondas no grafo reflete dependências lógicas: estrutura → conteúdo → execução → documentação.

## Task Dependency Graph

```json
{
  "waves": [
    { "id": 0, "tasks": ["1.1", "1.2"] },
    { "id": 1, "tasks": ["2.1", "2.2", "2.3", "3.1", "3.2", "3.3", "3.4", "4.1", "4.2", "4.3", "4.4", "5.1", "5.2", "5.3", "6.1", "6.2", "6.3", "6.4", "6.5", "7.1", "7.2", "7.3", "8.1", "8.2", "8.3", "8.4", "8.5", "9.1", "9.2", "9.3"] },
    { "id": 2, "tasks": ["10.1", "10.2", "11.1", "11.2", "11.3"] },
    { "id": 3, "tasks": ["12.1", "12.2"] }
  ]
}
```
