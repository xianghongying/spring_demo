### Kubernetes示例说明

此为演示从构建到部署的全部示例过程。

<font color="red" style="background:#FFF8DC;">**提示**：更多示例项目参考： <a href="https://github.com/jxlwqq/kubernetes-examples/" target="_blank">kubernetes-examples </a> 。</font>

### 构建代码

如下为示例源代码。

```shell
[root@master01 ~]# mkdir -p hello-spring/src/main/java/com/example/hello
[root@master01 ~]# mkdir -p hello-spring/src/main/resources

[root@master01 ~]# cd hello-spring
[root@master01 hello-spring]# vim src/main/java/com/example/hello/HelloApplication.java
package com.example.hello;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

@SpringBootApplication
@RestController
public class HelloApplication {

    public static void main(String[] args) {
        SpringApplication.run(HelloApplication.class, args);
    }

    @GetMapping("/")
    public String hello() {
        return "Hello, Spring, Deployment Succuss!!";
    }
}

[root@master01 hello-spring]# vim src/main/resources/application.yml
server:
  port: 8080
spring:
  application:
    name: hello-spring

[root@master01 hello-spring]# vim pom.xml 
<?xml version="1.0" encoding="UTF-8"?>
<project xmlns="http://maven.apache.org/POM/4.0.0"
         xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"
         xsi:schemaLocation="http://maven.apache.org/POM/4.0.0 
         http://maven.apache.org/xsd/maven-4.0.0.xsd">
    <modelVersion>4.0.0</modelVersion>

    <parent>
        <groupId>org.springframework.boot</groupId>
        <artifactId>spring-boot-starter-parent</artifactId>
        <version>3.4.3</version>
        <relativePath/>
    </parent>

    <groupId>com.example</groupId>
    <artifactId>hello-spring</artifactId>
    <version>1.0.0</version>
    <name>hello-spring</name>

    <properties>
        <java.version>21</java.version>
    </properties>

    <dependencies>
        <dependency>
            <groupId>org.springframework.boot</groupId>
            <artifactId>spring-boot-starter-web</artifactId>
        </dependency>
    </dependencies>

    <build>
        <plugins>
            <plugin>
                <groupId>org.springframework.boot</groupId>
                <artifactId>spring-boot-maven-plugin</artifactId>
            </plugin>
        </plugins>
    </build>
</project>

[root@master01 hello-spring]# ll
total 16
drwxr-xr-x  3 root root 4096 Mar  9 15:33 ./
drwx------ 10 root root 4096 Mar  9 15:33 ../
-rw-r--r--  1 root root 1164 Mar  9 15:33 pom.xml
drwxr-xr-x  3 root root 4096 Mar  9 15:26 src/

[root@master01 hello-spring]# tree .
.
├── pom.xml
└── src
    └── main
        ├── java
        │   └── com
        │       └── example
        │           └── hello
        │               └── HelloApplication.java
        └── resources
            └── application.yml

8 directories, 3 files
```

### 构建镜像

如下为示例镜像构建：

```shell
[root@master01 hello-spring]# vim Dockerfile 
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
```

构建并提交：

```shell
[root@master01 hello-spring]# docker login registry.cn-hangzhou.aliyuncs.com -ux120952576@126.com

[root@master01 hello-spring]# docker buildx build \
    --platform linux/amd64,linux/arm64 \
    --cache-from=type=local,src=/root/.buildx-cache \
    --cache-to=type=local,dest=/root/.buildx-cache,mode=max \
    -t registry.cn-hangzhou.aliyuncs.com/xhyimages/hello-spring:v1.0.0 \
    --push .
```

### 正式部署

*   部署应用

在Kubernetes中部署该应用和服务。

```shell
[root@master01 demo]# kubectl create namespace test

[root@master01 demo]# vim hello-spring-deployment-and-service.yaml
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: hello-spring-dp
  namespace: test
spec:
  selector:
    matchLabels:
      name: hello-spring
  template:
    metadata:
      name: hello-spring
      labels:
        name: hello-spring
    spec:
      containers:
        - name: hello-spring
          image: registry.cn-hangzhou.aliyuncs.com/xhyimages/hello-spring:v1.0.0
          ports:
            - containerPort: 8080

---
apiVersion: v1
kind: Service
metadata:
  name: hello-spring-svc
  namespace: test
spec:
  selector:
    name: hello-spring
  ports:
    - port: 80
      targetPort: 8080
```

*   ingress暴露

创建 ingress 规则，暴露该服务。

```shell
[root@master01 demo]# vim hello-spring-ingress.yaml
---
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: hello-spring-ingress
  namespace: test
spec:
  ingressClassName: "nginx"
  rules:
  - host: spring.linuxsb.com
    http:
      paths:
      - path: /
        pathType: Prefix
        backend:
          service:
            name: hello-spring-svc
            port:
              number: 80
```

*   正式部署

```shell
[root@master01 demo]# kubectl apply -f hello-spring-deployment-and-service.yaml
[root@master01 demo]# kubectl apply -f hello-spring-ingress.yaml
```

### 确认验证

查看部署情况，以及通过域名进行访问。

```shell
[root@master01 demo]# kubectl -n test get pods -owide
NAME                            READY   STATUS    RESTARTS   AGE   IP            NODE       NOMINATED NODE   READINESS GATES
hello-flask-dp-cd7fc68b-xzhtp   1/1     Running   0          92s   10.10.30.87   worker02   <none>           <none>
[root@master01 demo]# kubectl -n test get svc -owide
NAME              TYPE        CLUSTER-IP      EXTERNAL-IP   PORT(S)   AGE   SELECTOR
hello-flask-svc   ClusterIP   10.20.233.109   <none>        80/TCP    95s   name=hello-flask
[root@master01 demo]# kubectl -n test get ingress -owide
NAME                  CLASS   HOSTS               ADDRESS        PORTS   AGE
hello-flask-ingress   nginx   flask.linuxsb.com   10.20.60.120   80      98s
[root@master01 demo]# echo '172.24.8.100 spring.linuxsb.com' >> /etc/hosts

[root@master01 demo]# curl spring.linuxsb.com
Hello, Spring, Deployment Succuss!
```
