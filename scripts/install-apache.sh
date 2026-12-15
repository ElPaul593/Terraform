#!/bin/bash
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive
apt-get update
apt-get install -y apache2
systemctl enable --now apache2
cat > /var/www/html/index.html <<'HTML'
<!DOCTYPE html>
<html lang="es">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>TechUStart | Terraform</title>
  <style>
    body { font-family: system-ui, sans-serif; background: #f1f5f9; color: #172033; margin: 0; padding: 48px 20px; }
    main { max-width: 720px; margin: auto; background: white; padding: 40px; border-radius: 12px; }
    .status { color: #166534; font-weight: bold; }
    h1 { color: #172033; }
  </style>
</head>
<body>
  <main>
    <p class="status">Servidor web operativo</p>
    <h1>TechUStart</h1>
    <p>Infraestructura de desarrollo desplegada en Microsoft Azure mediante Terraform.</p>
    <p>Ubuntu Server | Apache HTTP | Puerto 80</p>
    <hr>
    <p>Paúl Alejandro Larrea Aguilar — Script de Terraform P2</p>
  </main>
</body>
</html>
HTML
