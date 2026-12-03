FROM maven:3.9.9-eclipse-temurin-21 AS build
WORKDIR /workspace

RUN mkdir -p /root/.m2 && cat <<'EOF' > /root/.m2/settings.xml
<settings>
  <mirrors>
    <mirror>
      <id>aliyunmaven</id>
      <mirrorOf>central</mirrorOf>
      <name>Aliyun Central Mirror</name>
      <url>https://maven.aliyun.com/repository/public</url>
    </mirror>
  </mirrors>
</settings>
EOF

COPY backend/pom.xml backend/pom.xml
RUN mvn -B -f backend/pom.xml dependency:go-offline
COPY backend/src backend/src
RUN mvn -B -f backend/pom.xml -DskipTests package

FROM eclipse-temurin:21-jdk
WORKDIR /app
RUN groupadd -r appuser && useradd -r -g appuser -m appuser
COPY --from=build --chown=appuser:appuser /workspace/backend/target/javacourse-server-1.0.0.jar /app/app.jar
USER appuser
EXPOSE 8080
ENTRYPOINT ["sh", "-c", "exec java $JAVA_OPTS -Djavacourse.fastCompiler=true -jar /app/app.jar"]
