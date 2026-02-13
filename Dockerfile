# Flutter Dockerfile
FROM ghcr.io/cirruslabs/flutter:stable AS build

WORKDIR /app

# Ignore root warning and set cache location
ENV PUB_CACHE=/root/.pub-cache

# Copy pubspec files
COPY pubspec.yaml pubspec.lock ./

# Download dependencies with analytics suppressed
RUN flutter pub get --suppress-analytics

# Copy the rest of the application code
COPY . .

# Build the web application
RUN flutter config --enable-web
RUN flutter build web --release

# Use nginx for serving the web app
FROM nginx:alpine

# Copy the built web app to nginx
COPY --from=build /app/build/web /usr/share/nginx/html

# Copy nginx configuration
COPY nginx.conf /etc/nginx/nginx.conf

# Expose port 80
EXPOSE 80

# Start nginx
CMD ["nginx", "-g", "daemon off;"]
