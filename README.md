# 📝 Blog Simples em Azure Container Apps

Deploy de uma aplicação web estática (um **blog simples**) empacotada em um container Docker com **Nginx** e publicada na nuvem usando **Azure Container Apps**, com a imagem hospedada em um **Azure Container Registry (ACR)**.

> Projeto desenvolvido como prática do curso de **Azure** da [DIO](https://www.dio.me/), com o objetivo de **fixar na prática** todo o ciclo de containerização e deploy de uma aplicação: do build local até a aplicação rodando publicamente no Azure.

![Azure](https://img.shields.io/badge/Azure-Container_Apps-0078D4?logo=microsoftazure&logoColor=white)
![Docker](https://img.shields.io/badge/Docker-Nginx_Alpine-2496ED?logo=docker&logoColor=white)
![Bootstrap](https://img.shields.io/badge/Bootstrap-5.3-7952B3?logo=bootstrap&logoColor=white)
![PowerShell](https://img.shields.io/badge/PowerShell-Scripts-5391FE?logo=powershell&logoColor=white)

---

## 📌 Índice

- [Sobre o projeto](#-sobre-o-projeto)
- [Conceitos aprendidos](#-conceitos-aprendidos)
- [Arquitetura](#-arquitetura)
- [A aplicação (o blog)](#-a-aplicação-o-blog)
- [O Dockerfile](#-o-dockerfile)
- [Os scripts de deploy](#-os-scripts-de-deploy)
- [Passo a passo do deploy](#-passo-a-passo-do-deploy)
- [Evidências no Azure (screenshots)](#-evidências-no-azure-screenshots)
- [A aplicação rodando na nuvem](#-a-aplicação-rodando-na-nuvem)
- [Aviso de segurança](#-aviso-de-segurança)
- [Ambiente e ferramentas](#-ambiente-e-ferramentas)
- [Estrutura do repositório](#-estrutura-do-repositório)
- [Licença](#-licença)

---

## 🎯 Sobre o projeto

O objetivo foi **containerizar uma aplicação web e colocá-la no ar no Azure** usando o serviço **Azure Container Apps**, que executa containers de forma serverless (sem precisar gerenciar servidores ou orquestração de Kubernetes diretamente).

Todo o fluxo foi feito manualmente, comando por comando, no **VS Code** com **Docker** e no **PowerShell**, justamente para **aprender e fixar cada etapa** do processo. Ao longo do laboratório foram feitas **muitas pesquisas e resolução de problemas** até conseguir colocar a aplicação rodando corretamente — parte fundamental do aprendizado.

---

## 🧠 Conceitos aprendidos

- **Containerização** de uma aplicação estática com Docker e Nginx.
- Criação e teste de imagens Docker **localmente** antes de publicar.
- Uso do **Azure Container Registry (ACR)** como repositório privado de imagens.
- **Tag e push** de imagens para um registro na nuvem.
- Criação de um **Environment** de Container Apps (fronteira lógica/de rede).
- **Deploy** de um Container App com *ingress* externo (aplicação pública).
- Uso da **Azure CLI (`az`)** para orquestrar toda a infraestrutura via linha de comando.
- Boas práticas de **segurança** com credenciais (não versionar senhas).

---

## 🏗️ Arquitetura

```
┌──────────────┐   docker build    ┌──────────────┐   docker push    ┌──────────────────┐
│   Código do  │  ───────────────▶ │   Imagem     │  ──────────────▶ │  Azure Container │
│  blog (HTML) │                   │   Docker     │                  │  Registry (ACR)  │
└──────────────┘                   │ (Nginx+Blog) │                  │   murilermenacr  │
                                   └──────────────┘                  └────────┬─────────┘
                                                                               │ pull da imagem
                                                                               ▼
                                                                     ┌──────────────────┐
                                                                     │  Azure Container │
                                                                     │       App        │
                                                                     │  (ingress externo)│
                                                                     └────────┬─────────┘
                                                                              │
                                                                              ▼
                                                                        🌐 Internet
```

**Recursos provisionados no Resource Group `containerappslab03`:**

| Recurso | Tipo | Função |
|---|---|---|
| `blog-murilo-app` | Container App | A aplicação em si, rodando o container |
| `blog-murilo-env` | Container Apps Environment | Ambiente que hospeda o Container App |
| `murilermenacr` | Container Registry | Armazena a imagem Docker do blog |
| `workspace-containerappslab03...` | Log Analytics workspace | Coleta logs e métricas do ambiente |

---

## 💻 A aplicação (o blog)

A aplicação é um **blog simples** feito apenas com **HTML + JavaScript + Bootstrap 5**, sem backend. Ele serve para **demonstrar a aplicação rodando** dentro do container. Todo o armazenamento é feito no **`localStorage`** do navegador (não há banco de dados).

São **3 páginas**:

### `index.html` — Lista de posts
Página inicial que lista todos os posts salvos. Lê os posts do `localStorage` e renderiza cada um como um item clicável; se não houver posts, exibe *"Nenhum post encontrado."*. Também tem o botão **Criar Novo Post**.

### `create-post.html` — Criação de post
Formulário com **Título** e **Conteúdo**. Ao salvar, cria um post com um **ID único** (gerado via `Date.now()`), adiciona à lista no `localStorage` e redireciona de volta para a página inicial.

### `post-detail.html` — Detalhe do post + comentários
Lê o **ID do post pela URL** (`?id=...`), exibe o conteúdo completo e permite **adicionar comentários**. Os comentários também são salvos no `localStorage`, vinculados ao `postId`.

> 💡 Os comentários dos arquivos originais estavam em português e foram mantidos; o foco do laboratório é a **infraestrutura**, não a aplicação em si — que é intencionalmente simples.

---

## 🐳 O Dockerfile

A imagem é baseada em **`nginx:alpine`**, uma combinação enxuta (Alpine Linux é ~5 MB) que resulta em uma imagem pequena, rápida e com menor superfície de ataque. O Nginx atua como **servidor web estático**.

```dockerfile
FROM nginx:alpine

# Copia os arquivos do site para o diretório público padrão do Nginx
COPY Blog/html /usr/share/nginx/html

# Documenta que o container escuta na porta 80 (HTTP)
EXPOSE 80
```

**Como funciona:**

1. `FROM nginx:alpine` — parte de uma imagem que já tem o Nginx instalado e configurado.
2. `COPY Blog/html /usr/share/nginx/html` — copia os HTML do blog para a **raiz pública** que o Nginx serve por padrão. Por isso não é necessária nenhuma configuração extra.
3. `EXPOSE 80` — documenta a porta. O mapeamento real acontece no `docker run -p` (local) ou no `--target-port` (Azure).

> Havia uma linha comentada `# COPY nginx.conf ...` — ela só é necessária se você precisar de configuração customizada do Nginx (cache, gzip, rotas). Para servir arquivos estáticos, a config padrão já basta.

---

## ⚙️ Os scripts de deploy

Todos os comandos usados estão em [`scripts.ps1`](./scripts.ps1), executados no **PowerShell**. Abaixo, a explicação de cada etapa:

### 1. Build e teste local
```powershell
docker build -t blog-murilo-app:latest .
docker run -d -p 80:80 blog-murilo-app:latest
```
Constrói a imagem a partir do Dockerfile e roda o container em **detached mode** (`-d`, em segundo plano). O container fica acessível em `http://localhost`.

### 2. Login e Resource Group
```powershell
az login
az group create --name containerappslab03 --location eastus
```
Autentica no Azure e cria o **Resource Group** que agrupa todos os recursos na região *East US*.

### 3. Azure Container Registry (ACR)
```powershell
az acr create --resource-group containerappslab03 --name <acr-name> --sku Basic
az acr login --name <acr-name>
```
Cria um **registro privado de imagens** (SKU *Basic*, ideal para estudo) e faz login nele.

### 4. Tag e push da imagem
```powershell
docker tag blog-murilo-app:latest <acr-name>.azurecr.io/blog-murilo-app:latest
docker push <acr-name>.azurecr.io/blog-murilo-app:latest
```
Cria uma tag apontando para o endereço do ACR e **envia a imagem** para a nuvem.

### 5. Environment e Container App
```powershell
az containerapp env create --name blog-murilo-env --resource-group containerappslab03 --location eastus

az containerapp create `
  --name blog-murilo-app `
  --resource-group containerappslab03 `
  --image <acr-name>.azurecr.io/blog-murilo-app:latest `
  --environment blog-murilo-env `
  --target-port 80 `
  --ingress external `
  --registry-username <ACR_USERNAME_MOCK> `
  --registry-password <ACR_PASSWORD_MOCK> `
  --registry-server <acr-name>.azurecr.io
```
Cria o **Environment** (ambiente que hospeda os apps) e o **Container App**, com `--ingress external` para expor a aplicação **publicamente na internet**.

---

## 🚀 Passo a passo do deploy

Se quiser reproduzir o laboratório do zero:

```powershell
# 1. Build da imagem
docker build -t blog-app:latest .

# 2. (Opcional) Testar localmente -> http://localhost
docker run -d -p 80:80 blog-app:latest

# 3. Login no Azure
az login

# 4. Resource Group
az group create --name containerappslab03 --location eastus

# 5. Container Registry
az acr create --resource-group containerappslab03 --name <seu-acr> --sku Basic
az acr login --name <seu-acr>

# 6. Habilitar admin e obter credenciais do ACR
az acr update --name <seu-acr> --admin-enabled true
az acr credential show --name <seu-acr>

# 7. Tag e push
docker tag blog-app:latest <seu-acr>.azurecr.io/blog-app:latest
docker push <seu-acr>.azurecr.io/blog-app:latest

# 8. Environment
az containerapp env create --name blog-env --resource-group containerappslab03 --location eastus

# 9. Deploy do Container App
az containerapp create `
  --name blog-app `
  --resource-group containerappslab03 `
  --image <seu-acr>.azurecr.io/blog-app:latest `
  --environment blog-env `
  --target-port 80 `
  --ingress external `
  --registry-username <seu-acr> `
  --registry-password <senha-do-acr> `
  --registry-server <seu-acr>.azurecr.io
```

Ao final, a Azure CLI retorna a **URL pública** (FQDN) da aplicação.

---

## 📸 Evidências no Azure (screenshots)

### 1. Resource Groups criados no Azure
O Resource Group `containerappslab03` criado para o laboratório (ao lado do `DIO-PROJETOS`).

![Resource Groups no Azure](assets/01-resource-groups.png)

### 2. Recursos dentro do Resource Group
Todos os recursos provisionados dentro de `containerappslab03`: o **Container App**, o **Environment**, o **Container Registry** e o **Log Analytics workspace**.

![Recursos do Resource Group](assets/02-resource-group-recursos.png)

### 3. Imagem publicada no Container Registry
O repositório `blog-murilo-app` já disponível dentro do **Azure Container Registry** — evidência de que a imagem foi enviada com sucesso.

![Repositórios no ACR](assets/03-acr-repositories.png)

### 4. Revisões e réplicas do Container App
A revisão ativa do Container App em execução — confirmando que a **aplicação está rodando** no Azure.

![Revisões e réplicas](assets/04-revisions-replicas.png)

---

## 🌐 A aplicação rodando na nuvem

Aplicação publicada e acessível pela **URL pública** gerada pelo Azure Container Apps (endereço `*.azurecontainerapps.io`, ocultado nas imagens). As três telas do blog funcionando em produção:

### Lista de posts
A página inicial servida pelo container, exibindo os posts criados.

![Blog - lista de posts](assets/05-app-lista-posts.png)

### Criar novo post
O formulário de criação de post (título e conteúdo) funcionando no ambiente publicado.

![Blog - criar post](assets/06-app-criar-post.png)

### Detalhe do post e comentários
A página de detalhe exibindo o conteúdo completo do post e a área de comentários.

![Blog - detalhe do post](assets/07-app-detalhe-post.png)

---

## 🔒 Aviso de segurança

> ⚠️ **Dados sensíveis foram censurados neste repositório.**

Os scripts originais continham a **senha real do Container Registry**. Todas as **senhas, logins e chaves** foram substituídos por valores fictícios (**mock**), como `<ACR_PASSWORD_MOCK>` e `<ACR_USERNAME_MOCK>`.

**Boas práticas adotadas / recomendadas:**

- **Nunca** versione credenciais reais em um repositório Git.
- Obtenha as credenciais do ACR sob demanda com `az acr credential show --name <seu-acr>`.
- Em produção, prefira **Managed Identity** ou **Azure Key Vault** em vez de usuário/senha.
- Use o [`.gitignore`](./.gitignore) para proteger arquivos `.env`, `.pem`, `.key` etc.

---

## 🛠️ Ambiente e ferramentas

Todo o código e a criação da infraestrutura foram feitos com:

- **Visual Studio Code** — editor e integração com Docker.
- **Docker Desktop** — build e execução local dos containers.
- **PowerShell** — execução dos comandos da Azure CLI.
- **Azure CLI (`az`)** — provisionamento de todos os recursos.

Cada comando foi executado **manualmente e de forma incremental** para **aprender e fixar todos os conceitos** de criação de um Container App. O processo envolveu **bastante pesquisa e resolução de problemas** até a aplicação ficar rodando corretamente — o que fez parte essencial do aprendizado.

---

## 📂 Estrutura do repositório

```
container-apps-blog/
├── README.md                  # Este arquivo
├── LICENSE                    # Licença MIT
├── dockerfile                 # Definição da imagem (Nginx + Blog)
├── scripts.ps1                # Comandos de build e deploy (credenciais em mock)
├── .gitignore                 # Ignora segredos e artefatos
├── Blog/
│   └── html/                  # Aplicação (o blog)
│       ├── index.html         # Lista de posts
│       ├── create-post.html   # Criação de post
│       └── post-detail.html   # Detalhe do post + comentários
└── assets/                    # Screenshots do Azure para o README
    ├── 01-resource-groups.png
    ├── 02-resource-group-recursos.png
    ├── 03-acr-repositories.png
    ├── 04-revisions-replicas.png
    ├── 05-app-lista-posts.png
    ├── 06-app-criar-post.png
    └── 07-app-detalhe-post.png
```

---

## 📄 Licença

Distribuído sob a licença **MIT**. Veja o arquivo [`LICENSE`](./LICENSE) para mais detalhes.

---

<div align="center">

Feito com ☕ durante o curso de **Azure** da **[DIO](https://www.dio.me/)**

</div>
