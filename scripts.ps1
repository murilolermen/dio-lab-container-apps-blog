# =============================================================================
#  Scripts utilizados no laboratório de Azure Container Apps
#  Executados a partir do VS Code + PowerShell no Windows.
#
#  ATENÇÃO / SECURITY NOTE:
#  Todos os dados sensíveis (senhas, tokens e chaves) foram substituídos
#  por valores fictícios (MOCK). Nunca versione credenciais reais em um
#  repositório. Em produção use "az acr credential" com Key Vault, Managed
#  Identity ou variáveis de ambiente / secrets do pipeline.
# =============================================================================


# -----------------------------------------------------------------------------
# 1) Build da imagem Docker a partir do Dockerfile no diretório atual (".").
#    A tag "blog-murilo-app:latest" identifica a imagem localmente.
# -----------------------------------------------------------------------------
docker build -t blog-murilo-app:latest .


# -----------------------------------------------------------------------------
# 2) Executa o container em "detached mode" (-d).
#    Nesse modo o container roda em segundo plano (background) e o terminal
#    não fica "preso" ao processo — o Docker retorna apenas o ID do container.
#    -p 80:80  ->  mapeia a porta 80 do host para a porta 80 do container.
#    Teste local: abra http://localhost no navegador.
# -----------------------------------------------------------------------------
docker run -d -p 80:80 blog-murilo-app:latest


# -----------------------------------------------------------------------------
# 3) Autenticação na conta do Azure. Abre o navegador para login interativo.
# -----------------------------------------------------------------------------
az login


# -----------------------------------------------------------------------------
# 4) Cria o Resource Group que agrupará todos os recursos do laboratório.
#    --location eastus define a região dos recursos.
# -----------------------------------------------------------------------------
az group create --name containerappslab03 --location eastus


# -----------------------------------------------------------------------------
# 5) Cria o Azure Container Registry (ACR) — repositório privado de imagens.
#    --sku Basic é o nível mais econômico, suficiente para estudo.
# -----------------------------------------------------------------------------
az acr create --resource-group containerappslab03 --name murilermenacr --sku Basic


# -----------------------------------------------------------------------------
# 6) Faz login no ACR para permitir o push da imagem.
# -----------------------------------------------------------------------------
az acr login --name murilermenacr


# -----------------------------------------------------------------------------
# 7) Cria uma nova tag da imagem local apontando para o endereço do ACR.
#    Formato: <registro>.azurecr.io/<imagem>:<tag>
# -----------------------------------------------------------------------------
docker tag blog-murilo-app:latest murilermenacr.azurecr.io/blog-murilo-app:latest


# -----------------------------------------------------------------------------
# 8) Envia (push) a imagem para o ACR na nuvem.
# -----------------------------------------------------------------------------
docker push murilermenacr.azurecr.io/blog-murilo-app:latest


# -----------------------------------------------------------------------------
# Credenciais do ACR (VALORES FICTÍCIOS / MOCK — substituídos por segurança)
#   containerID = murilermenacr.azurecr.io/blog-murilo-app:latest
#   user        = <ACR_USERNAME_MOCK>
#   password    = <ACR_PASSWORD_MOCK>
# Para obter as credenciais reais em seu ambiente:
#   az acr credential show --name <seu-acr>
# -----------------------------------------------------------------------------


# -----------------------------------------------------------------------------
# 9) Cria o Environment do Container Apps — a fronteira lógica/rede que
#    hospeda um ou mais Container Apps e compartilha o Log Analytics.
# -----------------------------------------------------------------------------
az containerapp env create --name blog-murilo-env --resource-group containerappslab03 --location eastus


# -----------------------------------------------------------------------------
# 10) Cria o Container App a partir da imagem publicada no ACR.
#     --target-port 80    porta que a aplicação escuta dentro do container
#     --ingress external   expõe a aplicação publicamente na internet
#     --registry-*         credenciais para o Container App puxar a imagem do ACR
# -----------------------------------------------------------------------------
az containerapp create `
  --name blog-murilo-app `
  --resource-group containerappslab03 `
  --image murilermenacr.azurecr.io/blog-murilo-app:latest `
  --environment blog-murilo-env `
  --target-port 80 `
  --ingress external `
  --registry-username murilermenacr `
  --registry-password <ACR_PASSWORD_MOCK> `
  --registry-server murilermenacr.azurecr.io


# -----------------------------------------------------------------------------
# Alternativa equivalente em sintaxe de shell (bash/Cloud Shell), usando "\"
# como caractere de continuação de linha em vez de "`" (PowerShell):
#
# az containerapp create \
#   --name blog-murilo-app \
#   --resource-group containerappslab03 \
#   --location eastus \
#   --image murilermenacr.azurecr.io/blog-murilo-app:latest \
#   --environment blog-murilo-env \
#   --target-port 80 \
#   --ingress external \
#   --registry-username murilermenacr \
#   --registry-password <ACR_PASSWORD_MOCK> \
#   --registry-server murilermenacr.azurecr.io
# -----------------------------------------------------------------------------
