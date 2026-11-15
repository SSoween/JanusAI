import os
import subprocess
from flask import Flask, render_template_string
from werkzeug.middleware.proxy_fix import ProxyFix

app = Flask(__name__)
app.wsgi_app = ProxyFix(app.wsgi_app, x_for=1, x_proto=1, x_host=1, x_prefix=1)

SWITCH_SCRIPT = "/scripts/switch_mode.sh"

HTML = """
<!DOCTYPE html>
<html>
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>JanusAI Control</title>
    <style>
        body { font-family: -apple-system, sans-serif; background: #1a1a1a; color: #fff; text-align: center; padding: 20px; }
        h1 { font-size: 2em; margin-bottom: 30px; }
        .btn { display: block; width: 100%; padding: 15px; margin: 10px 0; font-size: 1.2em; border: none; border-radius: 10px; color: #fff; cursor: pointer; text-decoration: none; }
        .rag { background: #4CAF50; }
        .dev-single { background: #2196F3; }
        .dev-split { background: #00BCD4; }
        .dev-long { background: #9C27B0; }
        .dev-vision { background: #FF9800; }
        .mixed { background: #F44336; }
        .status { background: #607D8B; }
        .msg { margin-top: 20px; padding: 10px; background: #333; border-radius: 5px; }
    </style>
</head>
<body>
    <h1>🧠 JanusAI</h1>
    <p>Changer de mode :</p>
    <a href="/control/switch/rag" class="btn rag">RAG (Qwen)</a>
    <a href="/control/switch/dev-single" class="btn dev-single">Dev Single (Bonsai 16K)</a>
    <a href="/control/switch/dev-split" class="btn dev-split">Dev Split (Bonsai 16K)</a>
    <a href="/control/switch/dev-long" class="btn dev-long">Dev Long (Bonsai 128K)</a>
    <a href="/control/switch/dev-vision" class="btn dev-vision">Dev Vision (MiniCPM 256K)</a>
    <a href="/control/switch/dev-strata" class="btn dev-long" style="background: #E91E63;">Dev Strata (125B Coder)</a>
    <a href="/control/switch/mixed" class="btn mixed">Mixed</a>
    <a href="/control/switch/status" class="btn status">Statut</a>
    {% if message %}
    <div class="msg">{{ message }}</div>
    {% endif %}
</body>
</html>
"""

@app.route('/')
@app.route('/control')
@app.route('/control/')
def index():
    return render_template_string(HTML)

@app.route('/switch/<mode>')
@app.route('/control/switch/<mode>')
def switch(mode):
    allowed = ['rag', 'dev-single', 'dev-split', 'dev-long', 'dev-vision', 'dev-strata',  'mixed', 'status']
    if mode not in allowed:
        return render_template_string(HTML, message="Mode inconnu.")
    
    try:
        # On s'assure que l'environnement est propre
        env = os.environ.copy()
        env["HOME"] = "/home/soween"
        
        # Exécution du script
        result = subprocess.run([SWITCH_SCRIPT, mode], capture_output=True, text=True, timeout=180, env=env)
        
        # On affiche le code de retour ET les erreurs s'il y en a
        if result.returncode == 0:
            msg = f"✅ Mode {mode} exécuté avec succès."
        else:
            msg = f"⚠️ Mode {mode} exécuté avec le code {result.returncode}. Erreur : {result.stderr[:200]}"
            
    except subprocess.TimeoutExpired:
        msg = f"⏱️ Mode {mode} : timeout (le script a pris plus de 3 minutes)."
    except Exception as e:
        msg = f"❌ Erreur : {str(e)}"
    
    return render_template_string(HTML, message=msg)

if __name__ == '__main__':
    app.run(host='0.0.0.0', port=8091)
