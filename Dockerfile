# STAGE 1: BUILD
FROM eclipse-temurin:17-jdk AS build

WORKDIR /app

# Copy Maven wrapper and configuration
COPY .mvn/ .mvn/
COPY mvnw pom.xml ./

# Make Maven wrapper executable
RUN chmod +x mvnw

# Download dependencies
RUN ./mvnw dependency:go-offline

# Copy application source
COPY src/ src/

# Build application
RUN ./mvnw clean package -DskipTests


# STAGE 2: RUNTIME
FROM eclipse-temurin:17-jre

WORKDIR /app

# Create non-root user
RUN useradd -r -u 1001 springuser

# Copy executable JAR
COPY --from=build /app/target/demo-devops-0.0.1-SNAPSHOT.jar app.jar

# Change ownership
RUN chown springuser:springuser app.jar

# Switch to non-root user
USER springuser

EXPOSE 8080

ENTRYPOINT ["java", "-jar", "app.jar"]
