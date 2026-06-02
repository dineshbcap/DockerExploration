# =============================================================================
# DOCKERFILE — Instructions for building a Docker image.
#
# A Docker IMAGE is a read-only snapshot (like a ZIP of an OS + your app).
# A Docker CONTAINER is a running instance of that image (like unzipping + running it).
#
# This file uses a "multi-stage build":
#   Stage 1 (builder) — uses a full JDK image to compile and package the app.
#   Stage 2 (runtime) — uses a smaller JRE-only image to run the app.
#
# Why two stages?
#   The JDK (Java Development Kit) includes compilers and tools you don't need
#   at runtime. Splitting the stages keeps the final image small and secure.
# =============================================================================


# -----------------------------------------------------------------------------
# STAGE 1 — BUILD
# "AS builder" gives this stage a name so Stage 2 can reference it.
# -----------------------------------------------------------------------------

# FROM picks the base image — the starting OS + tools layer.
# maven:3.9-eclipse-temurin-17 is an official image that bundles BOTH Maven (the
# build tool) AND the JDK (Java compiler).  Using it here means we don't need to
# install Maven separately — it's already in the image.
FROM maven:3.9-eclipse-temurin-17 AS builder

# WORKDIR sets (and creates if missing) the working directory inside the image.
# All subsequent commands run relative to this path.
# Using /app is a common convention; you can choose any path.
WORKDIR /app

# COPY <src-on-your-machine> <dest-inside-image>
# Copy pom.xml first (before source code) so Docker can cache the dependency
# download layer. If only source code changes, Maven deps won't be re-downloaded.
COPY pom.xml .

# RUN executes a shell command during the image build (not at container start).
# "mvn dependency:go-offline" downloads all Maven dependencies into the image cache.
# The -B flag = batch mode (no interactive output, cleaner logs).
RUN mvn dependency:go-offline -B

# Now copy the actual source code.
# We do this AFTER downloading deps so that changing source code doesn't
# invalidate the dependency-download cache layer above.
COPY src ./src

# Build the project: compile + package into a JAR.
# -DskipTests skips unit tests during the Docker build (run them separately in CI).
RUN mvn package -DskipTests -B


# -----------------------------------------------------------------------------
# STAGE 2 — RUNTIME
# A fresh, minimal image — no JDK, no Maven, no build artifacts.
# Only the JRE (Java Runtime Environment) needed to run the JAR is included.
# -----------------------------------------------------------------------------

# eclipse-temurin:17-jre is ~3× smaller than the JDK variant.
FROM eclipse-temurin:17-jre

# Set working directory for the runtime container.
WORKDIR /app

# COPY --from=builder copies a file FROM the named build stage (not your machine).
# We grab only the compiled JAR — nothing else from the build stage travels here.
COPY --from=builder /app/target/app.jar app.jar

# EXPOSE documents which port the app listens on.
# This is metadata only — it does NOT publish the port to your host machine.
# Actual publishing happens with -p in "docker run" or the "ports:" key in docker-compose.
EXPOSE 8080

# CMD defines the default command that runs when the container starts.
# Format: ["executable", "arg1", "arg2"]  (exec form — preferred; no shell wrapping)
# "java -jar app.jar" starts the Java application.
CMD ["java", "-jar", "app.jar"]
