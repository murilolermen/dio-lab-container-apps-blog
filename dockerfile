# ---------------------------------------------------------------------------
# Imagem base: Nginx sobre Alpine Linux.
# Alpine é uma distribuição extremamente enxuta (~5 MB), o que gera uma
# imagem final pequena, com boot rápido e menor superfície de ataque.
# O Nginx atua aqui como servidor web estático para servir os arquivos do blog.
# ---------------------------------------------------------------------------
FROM nginx:alpine

# ---------------------------------------------------------------------------
# (Opcional) Copiar uma configuração customizada do Nginx.
# Deixado comentado porque a configuração padrão do Nginx já atende:
# ela serve automaticamente o conteúdo de /usr/share/nginx/html na porta 80.
# Descomente caso precise de rotas, cache, gzip ou headers específicos.
# ---------------------------------------------------------------------------
# COPY nginx.conf /etc/nginx/nginx.conf

# ---------------------------------------------------------------------------
# Copia os arquivos do site para o diretório público padrão do Nginx.
# Origem:  Blog/html  (arquivos HTML do blog no contexto de build)
# Destino: /usr/share/nginx/html  (raiz que o Nginx serve por padrão)
# ---------------------------------------------------------------------------
COPY Blog/html /usr/share/nginx/html

# ---------------------------------------------------------------------------
# Documenta que o container escuta na porta 80 (HTTP).
# EXPOSE é informativo: o mapeamento efetivo é feito no "docker run -p"
# ou pelo "--target-port" no Azure Container Apps.
# ---------------------------------------------------------------------------
EXPOSE 80
