FROM gradle:8.10.2-jdk17-alpine AS build
WORKDIR /home/gradle/src
COPY --chown=gradle:gradle build.gradle settings.gradle ./
COPY --chown=gradle:gradle src ./src
RUN gradle --no-daemon bootJar \
 && mkdir -p /tmp/unpacked \
 && cd /tmp/unpacked \
 && jar xf /home/gradle/src/build/libs/shoplite.jar \
 && MODS="$(jdeps --ignore-missing-deps -q --recursive --multi-release 17 --print-module-deps --class-path 'BOOT-INF/lib/*' /home/gradle/src/build/libs/shoplite.jar)" \
 && jlink --add-modules "${MODS},jdk.crypto.ec,jdk.unsupported" \
      --strip-debug --no-man-pages --no-header-files --compress=2 \
      --output /home/gradle/jre

FROM alpine:3.20
WORKDIR /app
RUN addgroup -S app && adduser -S app -G app
COPY --from=build /home/gradle/jre /opt/jre
COPY --from=build /home/gradle/src/build/libs/shoplite.jar /app/shoplite.jar
ENV PATH="/opt/jre/bin:${PATH}"
USER app
ARG APP_VERSION=dev
ENV APP_VERSION=${APP_VERSION}
EXPOSE 8080
HEALTHCHECK --interval=10s --timeout=3s --start-period=25s --retries=5 \
  CMD wget -q -O /dev/null http://127.0.0.1:${SERVER_PORT:-8080}/actuator/health || exit 1
ENTRYPOINT ["java", "-jar", "/app/shoplite.jar"]
