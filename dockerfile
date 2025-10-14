# Use the official nginx image
FROM nginx:alpine

# Copy your HTML and CSS files to the nginx html directory
COPY index.html /usr/share/nginx/html/
COPY styles.css /usr/share/nginx/html/

# Expose port 80
EXPOSE 80

# Nginx starts automatically, so no CMD needed
