"""
Sample Flask Application
This is a simple web application to test container builds
"""
from flask import Flask, jsonify
import os

app = Flask(__name__)

@app.route('/')
def hello():
    return jsonify({
        "message": "Hello from Fargate Docker!",
        "hostname": os.environ.get("HOSTNAME", "unknown"),
        "version": "1.0.0"
    })

@app.route('/health')
def health():
    return jsonify({"status": "healthy"})

if __name__ == '__main__':
    app.run(host='0.0.0.0', port=8080)
