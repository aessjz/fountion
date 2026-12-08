#!/bin/bash
# 奇异点AI官网静态站 - 阿里云 ECS 一键部署（Alibaba Cloud Linux 3）
set -e
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin

echo "== 1/5 install nginx =="
if ! command -v nginx >/dev/null 2>&1; then
  dnf install -y nginx || yum install -y nginx
fi
nginx -v || true

echo "== 2/5 download site package =="
cd /tmp
rm -rf sitepkg site.tgz
mkdir -p sitepkg
URL1="https://codeload.github.com/aessjz/fountion/tar.gz/refs/heads/main"
URL2="https://ghfast.top/https://github.com/aessjz/fountion/archive/refs/heads/main.tar.gz"
if ! curl -fL --retry 3 --connect-timeout 15 -o site.tgz "$URL1"; then
  echo "fallback mirror"
  curl -fL --retry 3 --connect-timeout 15 -o site.tgz "$URL2"
fi
tar xzf site.tgz -C sitepkg
PKG=$(ls -d /tmp/sitepkg/*/ | head -1)
echo "pkg=$PKG"

echo "== 3/5 publish files =="
mkdir -p /var/www/site
cp -a "${PKG}site/." /var/www/site/
rm -f /var/www/site/deploy.sh
chmod -R a+r /var/www/site
ls -la /var/www/site

echo "== 4/5 nginx config =="
cat > /etc/nginx/conf.d/qiidian-site.conf <<'NGX'
server {
    listen 80;
    server_name _;
    root /var/www/site;
    index index.html;
    charset utf-8;
    access_log /var/log/nginx/qiidian_access.log;

    location = / { try_files /index.html =404; }
    location / { try_files $uri $uri/ =404; }
}
NGX
if [ -f /etc/nginx/conf.d/default.conf ]; then
  mv -f /etc/nginx/conf.d/default.conf /etc/nginx/conf.d/default.conf.bak
fi
command -v getenforce >/dev/null 2>&1 && setenforce 0 || true
nginx -t
systemctl enable nginx
systemctl restart nginx

echo "== 5/5 verify =="
sleep 1
curl -sS -o /dev/null -w "local_root=%{http_code}\n" http://127.0.0.1/ || true
curl -sS -o /dev/null -w "local_features=%{http_code}\n" http://127.0.0.1/features.html || true
echo "== deploy done =="
