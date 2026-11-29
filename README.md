# DermaPura Cosméticos

Projeto em dupla de Análise e Desenvolvimento de Sistemas do SENAI. O Case 3 do LAB11 de DevOps publica a one-page de uma fabricante de cosméticos e produtos de higiene pessoal em uma EC2 com Amazon Linux 2023. O HTML original do professor está na raiz do repositório.

## Arquitetura

Um push na branch `main` aciona o GitHub Actions. Um executor hospedado pelo GitHub constrói a imagem do Dockerfile e inicia o Nginx para testar a configuração, a resposta HTTP, o conteúdo integral do HTML e os elementos de identificação no rodapé. A imagem recebe a identificação do commit e é transferida como artefato entre os dois jobs. O segundo job usa um runner exclusivo da EC2 DermaPura. Ele verifica o ID da instância, testa a imagem em uma porta local temporária e troca o contêiner em produção. Se o teste na porta 80 falhar durante a troca, o script tenta voltar ao contêiner anterior.

Os visitantes acessam a porta 80. O texto “Uptime” é um contador JavaScript iniciado ao abrir a página. O histórico de execuções e os logs do GitHub permitem acompanhar as publicações. Uma instância única pode apresentar uma breve interrupção durante a troca e constitui um ponto único de falha.

## Organização

- `index.html` contém a página do Case 3.
- `Dockerfile` usa a imagem Nginx Alpine, copia a página para a raiz do servidor e declara a porta 80. O mapeamento para a porta do host é feito no comando de execução.
- `.github/workflows/publicar.yml` define as etapas de CI e CD.
- `ops/publicar.sh` implanta e verifica a imagem na EC2 de destino.

## Configuração de implantação

Usar repositório privado e restringir a escrita aos integrantes de confiança. O runner com acesso ao Docker tem privilégios equivalentes aos de administrador da máquina. O professor precisará de acesso de leitura para abrir o link do repositório privado. Não registrar o runner em outro repositório ou instância.

Na instância dermapura-devops, conferir se o serviço Docker está ativo, se o contêiner inicial dermapura-site existe, se há espaço livre em disco e se o serviço de metadados IMDSv2 está acessível. O runner precisa alcançar o GitHub e os serviços de artefatos por HTTPS. O job de implantação não utiliza chaves de acesso AWS, o arquivo PEM ou uma regra SSH para a internet.

Em Settings → Actions → Runners → New self-hosted runner, selecionar Linux e x64. Usar as instruções de download e conferência de hash apresentadas pelo GitHub. Registrar como usuário de serviço dedicado, com acesso ao Docker, usando o token temporário exibido na sessão privada e a etiqueta adicional `dermapura-devops`. Instalar e iniciar o serviço conforme a tela do GitHub. Conferir o estado Idle antes do primeiro deploy. A EC2 e o laboratório precisam estar ativos durante a execução. Consultar as restrições e o saldo da turma no Learner Lab.

## Validação da entrega

Em Actions, abrir uma execução e conferir os dois jobs verdes. Abrir “Construir com o Dockerfile” para a evidência da imagem e o último passo de publicação para o commit e o hash servido. Para demonstrar a atualização, fazer uma pequena alteração visível no texto do rodapé, preservando o rótulo web-srv-01. Após a execução, abrir o IP público atual, atualizar a página e conferir a mudança. As evidências devem corresponder às execuções efetivamente realizadas.
