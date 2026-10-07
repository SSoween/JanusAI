# 🛠️ Tools intégrés — JanusAI
Deux serveurs d'outils (tools) sont disponibles en complément des modèles LLM.
Ils permettent à l'IA d'agir concrètement : exécuter du code, interagir avec GitHub.

## 1. Open Terminal
Conteneur Docker isolé offrant un shell complet (bash, Python, git, curl, jq…).

**Ce qu'il permet** :
- Écrire et exécuter du code dans une sandbox
- Manipuler des fichiers
- Installer des packages (pip, apt)
- Lancer des serveurs locaux
- Déboguer en lisant les erreurs réelles

**Configuration** :
- Image : `ghcr.io/open-webui/open-terminal:latest`
- Port : `127.0.0.1:8000`
- Réseau : `ai-net`
- Volume persistant : `open-terminal:/home/user`

**Ajout dans Open WebUI** :
Admin Settings → Integrations → Terminal → Open Terminal
- URL : `http://open-terminal:8000`
- API Key : (définie dans `OPEN_TERMINAL_API_KEY`)

## 2. GitHub MCP Server
Serveur MCP exposant les opérations GitHub comme outils appelables par le LLM.

**Ce qu'il permet** :
- Lister les dépôts, branches, commits, PRs, issues
- Créer / modifier des fichiers
- Créer des branches, commits, PRs
- Lire le contenu de n'importe quel fichier d'un dépôt

**Configuration** :
- Image : `ghcr.io/github/github-mcp-server:latest`
- Commande : `["http", "--port", "8080"]`
- Port : `127.0.0.1:11002`
- Réseau : `ai-net`
- Token : variable d'environnement `GITHUB_PERSONAL_ACCESS_TOKEN` (scope `repo`)

**Ajout dans Open WebUI** :
Admin Settings → Integrations → External Tool Servers → +
- Type : `MCP Streamable HTTP`
- URL : `http://mcp-github:8080/mcp`
- Auth : Bearer + token GitHub

## 3. Prérequis — Tool Calling natif
Pour que ces tools fonctionnent, le modèle doit supporter le tool calling.
- Qwen 2.5 7B : OK (mode `rag`)
- Ternary Bonsai 27B : nécessite `--jinja` (déjà activé) + Function Calling = Native

**Contexte recommandé** :
- Mode `dev-single` (16K) : suffisant pour Open Terminal seul
- Mode `dev-long` (128K) : **nécessaire** pour GitHub MCP (les définitions d'outils pèsent 20K tokens)