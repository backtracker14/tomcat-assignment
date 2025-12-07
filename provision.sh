#!/bin/bash

# Stop the script immediately if any command fails 
set -e

echo "--- STARTING PROVISIONING ---"

# 1. Update package lists
echo "Updating package repositories..."
sudo apt-get update

# 2. Install Java 8 and Nginx
echo "Installing Java 8 and Nginx..."
sudo apt-get install -y openjdk-8-jdk nginx

# 3. Install Tomcat 9
TOMCAT_VERSION="9.0.91"
echo "Downloading Tomcat $TOMCAT_VERSION..."
cd /tmp
wget https://archive.apache.org/dist/tomcat/tomcat-9/v$TOMCAT_VERSION/bin/apache-tomcat-$TOMCAT_VERSION.tar.gz

# Create a dedicated user for Tomcat
# Check if the user exists first to avoid errors on re-running
if ! id "tomcat" &>/dev/null; then
    sudo useradd -m -U -d /opt/tomcat -s /bin/false tomcat
fi

# Extract Tomcat to /opt/tomcat
echo "Extracting Tomcat..."
sudo mkdir -p /opt/tomcat
sudo tar -xf apache-tomcat-$TOMCAT_VERSION.tar.gz -C /opt/tomcat --strip-components=1

# Fix permissions so the 'tomcat' user owns the files
sudo chown -R tomcat:tomcat /opt/tomcat
sudo chmod +x /opt/tomcat/bin/*.sh

# 4. Change Tomcat port to 7070
echo "Configuring Tomcat to run on port 7070..."
sudo sed -i 's/port="8080"/port="7070"/g' /opt/tomcat/conf/server.xml

# 5. Create a System Service so Tomcat runs automatically
echo "Creating Tomcat Service..."
cat <<EOF | sudo tee /etc/systemd/system/tomcat.service
[Unit]
Description=Apache Tomcat Web Application Container
After=network.target

[Service]
Type=forking
User=tomcat
Group=tomcat
Environment="JAVA_HOME=/usr/lib/jvm/java-8-openjdk-amd64"
Environment="CATALINA_PID=/opt/tomcat/temp/tomcat.pid"
Environment="CATALINA_HOME=/opt/tomcat"
Environment="CATALINA_BASE=/opt/tomcat"
ExecStart=/opt/tomcat/bin/startup.sh
ExecStop=/opt/tomcat/bin/shutdown.sh

[Install]
WantedBy=multi-user.target
EOF

# Reload systemd
sudo systemctl daemon-reload
sudo systemctl start tomcat
sudo systemctl enable tomcat

# 6. Configure Nginx Reverse Proxy
echo "Setting up Nginx Reverse Proxy..."
cat <<EOF | sudo tee /etc/nginx/sites-available/default
server {
    listen 80;
    server_name myapp.local;

    location / {
        proxy_pass http://localhost:7070;
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto \$scheme;
    }
}
EOF

# Restart Nginx
sudo systemctl restart nginx

echo "SUCCESS: Provisioning complete."