# Stage 1: build the JAR inside Docker, so no local Maven or target/ folder is needed
FROM maven:3.9-eclipse-temurin-11 AS build
WORKDIR /build
COPY pom.xml .
RUN mvn -B dependency:go-offline
COPY src ./src
RUN mvn -B clean package

# Stage 2: small runtime image that runs as a non-root user
FROM eclipse-temurin:11-jre
WORKDIR /app
RUN useradd --system --uid 10001 appuser
COPY --from=build /build/target/insure-me-1.0.jar app.jar
USER 10001
EXPOSE 8081
ENTRYPOINT ["java", "-jar", "app.jar"]
