# ========== 阶段1: 构建阶段 ==========
FROM docker.1ms.run/library/maven:3.9.12 AS build
WORKDIR /app

COPY pom.xml .
RUN mvn dependency:go-offline

COPY src ./src
RUN mvn clean package -DskipTests

# ========== 阶段2: 运行阶段 ==========
FROM docker.1ms.run/library/eclipse-temurin:21-jre-noble
WORKDIR /app

COPY --from=build /app/target/hello-spring-1.0.0.jar app.jar

EXPOSE 8080

ENTRYPOINT ["java", "-jar", "app.jar"]
