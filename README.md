# CEN4802 Release Readiness Checker

**Author:** Destry Jinks

The Release Readiness Checker is a small Java web application that evaluates whether a software release meets defined readiness criteria. Users enter the number of passing tests, total tests, and unresolved critical defects.

The application calculates the test pass rate, displays the number of failed tests, and reports whether the release is ready.

The project uses Java, Spring Boot, Maven, JUnit, and GitHub Actions. It serves as the foundation for Software Integration and DevOps assignments involving testing, automated builds, continuous integration, deployment, and analysis.

## Building the Application

The project uses Maven as its automated build tool.

From the project directory, run:

```cmd
mvn clean package
```

Maven automatically:

- removes previous build output,
- compiles the Java source code,
- processes application resources,
- compiles and runs the automated tests, and
- packages the application as an executable Spring Boot JAR.

The generated executable artifact is:

`target/cen4802-0.0.1-SNAPSHOT.jar`

## Automated Testing

The project uses JUnit through the Spring Boot testing dependencies to provide automated unit testing.

Run the complete test suite with:

```cmd
mvn test
```

The unit tests for `ReadinessService` verify multiple release-readiness and input-validation scenarios, including:

- a release meeting the 95% threshold with no critical defects,
- a release falling below the required test-pass threshold,
- critical defects blocking an otherwise ready release,
- passing tests exceeding the total number of tests,
- negative critical-defect values, and
- a total test count of zero.

An additional application test verifies that the Spring Boot application context loads successfully.

The tests are also executed automatically during the normal Maven build:

```cmd
mvn clean package
```

A build will fail if an automated test fails, preventing the Maven packaging phase from completing successfully.

## Continuous Integration

The project uses GitHub Actions to automate compilation, testing, and packaging whenever new changes are introduced.

The workflow configuration is located at:

`.github/workflows/ci.yml`

The workflow is triggered by:

- pushes to the `main` branch,
- pull requests targeting `main`, and
- manual execution through the GitHub Actions interface.

### CI Build Process

GitHub Actions executes the following steps:

1. Checks out the repository revision associated with the workflow execution.
2. Configures a GitHub-hosted Ubuntu runner with Eclipse Temurin JDK 21.
3. Configures Maven dependency caching.
4. Executes the existing Maven build and test process.
5. Uploads the resulting executable JAR as a downloadable artifact.

The CI system executes:

```cmd
mvn --batch-mode clean package
```

Maven's existing build lifecycle handles compilation, resource processing, unit testing, and packaging. GitHub Actions does not require separate commands for each operation.

If the Maven build or a unit test fails, the workflow reports a failed execution.

### CI Build Artifacts

Successful CI executions generate:

`target/cen4802-0.0.1-SNAPSHOT.jar`

GitHub Actions uploads this file under the artifact name:

`release-readiness-checker`

The artifact can be retrieved from the Artifacts section of the corresponding workflow run on GitHub.

The workflow can be viewed at:

https://github.com/oshhhtv/cen4802/actions

## Running the Packaged Application

After building the project, run the generated JAR with:

```cmd
java -jar target\cen4802-0.0.1-SNAPSHOT.jar
```

Then open a web browser and navigate to:

`http://localhost:8080`

For development purposes, the application can also be launched through the Maven Wrapper with:

```cmd
mvnw.cmd spring-boot:run
```

## Containerization

The application can be packaged and executed using Docker Desktop with the WSL 2 backend.

The existing Maven build process remains responsible for compiling, testing, and packaging the application:

```bash
mvn package
```

This produces the executable Spring Boot JAR:

```text
target/cen4802-0.0.1-SNAPSHOT.jar
```

The Dockerfile does not rebuild the Java project. Instead, it uses the previously packaged Maven artifact and places it into a Java 21 runtime image.

Build the container image with:

```bash
docker build -t cen4802-readiness:v2 .
```

Run the container with:

```bash
docker run -d --name cen4802-readiness-v2 -p 8080:8080 cen4802-readiness:v2
```

The application is then available at:

```text
http://localhost:8080
```

The `.dockerignore` file excludes unnecessary repository and generated build content from the Docker build context while retaining the packaged application JAR required by the Dockerfile.

## Kubernetes Deployment

The containerized application can be deployed locally using Kubernetes provided by Docker Desktop. The deployment reuses the existing `cen4802-readiness:v2` container image produced through the previously established Maven and Docker workflow.

Kubernetes configuration files are stored in:

```text
k8s/deployment.yaml
k8s/service.yaml
```

The Deployment initially requests two application replicas and runs the existing container image on port 8080. The Service uses the `app: cen4802-readiness` label to provide a stable network endpoint for the application Pods.

Deploy the application with:

```bash
kubectl apply -f k8s/deployment.yaml
kubectl apply -f k8s/service.yaml
```

Verify the deployment with:

```bash
kubectl get deployment cen4802-readiness
kubectl get pods -l app=cen4802-readiness
kubectl get service cen4802-readiness
```

For local browser access, forward host port 8081 to the Kubernetes Service:

```bash
kubectl port-forward service/cen4802-readiness 8081:8080
```

The deployed application is then available at:

```text
http://localhost:8081
```

The Deployment can be managed independently of the application build process. For example, the application was scaled from two replicas to three with:

```bash
kubectl scale deployment cen4802-readiness --replicas=3
```

Kubernetes created an additional Pod and reconciled the Deployment to a healthy `3/3` state.

The deployed resources can be removed using:

```bash
kubectl delete -f k8s/service.yaml -f k8s/deployment.yaml
```

After deletion, the Deployment and Service return `NotFound`, and no Pods with the application label remain.

## Application Logging

The Release Readiness Checker uses Spring Boot's default SLF4J and Logback logging stack. No additional logging dependency is required beyond the existing Spring Boot application dependencies.

Application logging is configured in:

```text
src/main/resources/application.properties
```

The default configuration records application messages at the `INFO` level and above:

```properties
logging.level.root=INFO
logging.level.com.oshhhtv.cen4802=INFO
```

Logs are written to both the console and:

```text
logs/release-readiness.log
```

The configured format includes the timestamp, severity level, thread, logger name, and descriptive message. The generated `logs/` directory is ignored by Git because log files are runtime output rather than project source.

Application events use several logging levels:

- `DEBUG` records detailed readiness calculations and diagnostic values.
- `INFO` records routine readiness requests and successful release-ready evaluations.
- `WARN` records release-blocking conditions and rejected invalid input.
- `ERROR` records validation failures handled by the controller, including exception details useful for troubleshooting.

For example, a normal readiness request records the supplied test and defect counts, while invalid values such as more passed tests than total tests produce both a warning and a handled error record.

The standard application configuration suppresses `DEBUG` output to avoid unnecessary operational noise. Diagnostic logging can be enabled temporarily at runtime without changing the packaged application:

```bash
java -jar target/cen4802-0.0.1-SNAPSHOT.jar --server.port=8083 --logging.level.com.oshhhtv.cen4802=DEBUG --logging.file.name=logs/release-readiness-debug.log
```

This runtime override adds calculation-level diagnostic entries while leaving the application's behaviour unchanged.

Logs can be examined and filtered using standard command-line tools. For example:

```cmd
findstr /c:" WARN " /c:" ERROR " logs\release-readiness.log
```

or a specific request can be isolated using contextual values:

```cmd
findstr /c:"passedTests=101" logs\release-readiness.log
```

During logging verification, repeated application requests produced more than 100 meaningful log entries. Filtering the larger log set made it possible to isolate release-blocking warnings and validation errors without inspecting every routine entry individually.

## Systems Monitoring

The Release Readiness Checker uses Docker Desktop's built-in monitoring facilities to observe container CPU utilization, memory consumption, process/thread counts, and operational status.

### Monitoring Environment

The application is packaged using the existing Maven and Docker workflow:

```cmd
mvn package
docker build -t cen4802-readiness:monitoring-a8 .
docker run -d --name cen4802-monitor-a8 -p 8084:8080 cen4802-readiness:monitoring-a8
```

The application is accessible at `http://localhost:8084`. Docker provides resource measurements for the running container through:

```cmd
docker stats --no-stream cen4802-monitor-a8
```

### Workload Generation

The `scripts/monitor-workload.ps1` script generates concurrent HTTP requests against the application readiness endpoint. The workload can be reproduced using:

```cmd
powershell -NoProfile -ExecutionPolicy Bypass -File "scripts\monitor-workload.ps1" -DurationSeconds 90 -Workers 8
```

This executes readiness evaluations through eight concurrent workers for approximately 90 seconds and reports successful and failed HTTP requests.

### Monitoring Results

Six container measurements were collected under each operating condition.

| Measurement | Idle Baseline | Workload | Post-Workload Recovery |
|---|---:|---:|---:|
| Average CPU utilization | 0.107% | 164.75% | 0.085% |
| Average memory consumption | 186.67 MiB | 223.17 MiB | 220.70 MiB |
| PIDs | 48 | 48 | 48 |

During the completed workload, the application successfully processed 59,367 HTTP requests with zero reported failures.

Docker CPU utilization exceeded 100% during workload execution because container CPU usage can span multiple logical processors. CPU consumption returned to approximately its original idle level after the workload completed.

Memory consumption increased under load and remained above its initial baseline afterward. This may reflect retained JVM memory allocations, although longer-term monitoring would be necessary to investigate possible memory growth.

### Operational Investigation

The following commands were used to examine container health and application functionality:

```cmd
docker inspect cen4802-monitor-a8
docker top cen4802-monitor-a8
docker logs --tail 20 cen4802-monitor-a8
```

The investigation confirmed that the container remained running, its restart count was zero, and Docker reported no out-of-memory termination. A subsequent HTTP request returned `200 OK` and a valid `READY` response.

These measurements demonstrate that the application continued functioning after the workload and that its elevated CPU activity was temporary. They do not constitute a formal capacity or memory-leak assessment.

## Tests Needed for Release Threshold

The web interface also displays the number of additional passing tests required to reach the 95% release-readiness threshold. This feature was added before rebuilding the Maven package and Docker image to verify that the rebuilt container was running the updated application.

## Release Criteria

A release is considered **READY** only when:

- at least 95% of its tests pass, and
- there are zero unresolved critical defects.

If either condition is not satisfied, the application reports that the release is **NOT READY**.

The application also validates its input to prevent invalid values, such as reporting more passing tests than total tests or entering a negative number of critical defects.

## Failed-Test Counter

The web interface displays the number of failed tests alongside the release-readiness result.

The calculation is:

`Failed tests = Total tests - Passed tests`

For example, 95 passing tests out of 100 produce five failed tests.

This enhancement is implemented in the browser interface and does not modify the existing release-readiness rules or backend API.

The existing JUnit tests verify the Java application logic. The failed-test counter is a JavaScript feature and was additionally verified through manual browser testing.

## Assignment 9 - JVM Profiling and Logging Optimisation

### Profiling Environment

Java Flight Recorder (JFR), jcmd and the jfr command-line utility were used to investigate the Spring Boot application running on Java 25. The profiling experiment compared normal INFO application logging against reduced WARN logging. Both configurations used port 8085, eight concurrent workload workers and a configured duration of 90 seconds.

### Reproducing the Quiet Configuration

The default application.properties retains INFO logging. The optional application-quiet.properties profile selects port 8085, WARN logging for com.oshhhtv.cen4802 and a separate quiet log file.

```cmd
mvn package
java -jar target\cen4802-0.0.1-SNAPSHOT.jar --spring.profiles.active=quiet
```

In another terminal, generate application activity using:

```cmd
powershell -NoProfile -ExecutionPolicy Bypass -File scripts\monitor-workload.ps1 -DurationSeconds 90 -Workers 8 -BaseUrl http://localhost:8085
```

JFR recordings were captured using jcmd JFR.start with settings=profile and exported using jcmd JFR.stop. The jfr view utility was used to examine CPU samples, allocation pressure and garbage-collection pauses.

### Experimental Results

| Measurement | INFO logging | WARN logging |
| --- | ---: | ---: |
| Successful requests | 653,845 | 1,323,796 |
| Failed requests | 0 | 0 |
| Average GC pause | 0.746 ms | 0.772 ms |
| Maximum GC pause | 4.13 ms | 3.55 ms |
| P95 GC pause | 1.68 ms | 1.13 ms |
| Relative byte-array allocation pressure | 22.41% | 8.64% |

Reducing application logging coincided with a 102.5% increase in successful request count, approximately 2.02 times the original result. JFR CPU sampling showed broadly comparable overall machine utilisation and relatively short garbage-collection pauses in both configurations. Logback LoggingEvent appeared among the leading allocation classes under INFO logging but was absent from the top 25 under WARN logging.

### Diagnostic Verification

The quiet profile returned HTTP 200 and READY for valid inputs. An invalid request returned HTTP 400 while preserving service WARN and controller ERROR log messages. Routine request and release-ready INFO messages were suppressed.

### Interpretation and Limitations

The results support reduced routine logging as a promising performance optimisation, but the experiment consisted of one measured run per configuration. The JFR recordings lasted 603 and 701 seconds respectively, so whole-recording event totals cannot be treated as equivalent workload measurements. Relative allocation percentages are not absolute allocated-byte counts. Additional repeated, alternating trials would be needed to establish a reliable causal performance estimate.

Profiling recordings in target and generated runtime logs are diagnostic outputs and are not required in the submitted source archive.

## Assignment 10 - Infrastructure as Code with Terraform

### Infrastructure Environment

Assignment 10 introduces Infrastructure as Code (IaC) using HashiCorp Terraform 1.17.1 and the `kreuzwerker/docker` provider version 4.6.0.

Terraform manages three resources supporting the existing Spring Boot application:

- `docker_image.app` - Builds the application image from the existing Dockerfile.
- `docker_network.app` - Creates an isolated Docker bridge network.
- `docker_container.app` - Runs the Java application with explicitly defined resource and networking settings.

The infrastructure configuration is stored in `terraform/main.tf`. The `.terraform.lock.hcl` file records the selected provider dependency.

The infrastructure uses Docker Desktop locally and requires no cloud account or paid services.

### Infrastructure Lifecycle

The project was initialised and validated using:

```cmd
terraform -chdir=terraform init
terraform -chdir=terraform validate
```

Validation completed successfully.

The initial infrastructure execution plan proposed creating three resources:

```text
Plan: 3 to add, 0 to change, 0 to destroy.
```

The initial deployment used a 512 MiB memory limit and exposed the application at `http://localhost:8086`.

Terraform successfully provisioned the application image, bridge network and container. Docker inspection confirmed their existence and configuration, while an HTTP request to the application's readiness endpoint returned `200 OK` and `READY`.

### Infrastructure Modification

The Terraform configuration was modified to increase the container memory limit from 512 MiB to 768 MiB and change the published host port from 8086 to 8087.

Terraform determined that the container required replacement because of the published-port change:

```text
Plan: 1 to add, 0 to change, 1 to destroy.
```

Applying the plan replaced the existing container while preserving the application image and network.

Independent Docker inspection confirmed the updated memory limit of 805,306,368 bytes and the new port mapping of `127.0.0.1:8087` to container port `8080`.

The application continued returning `HTTP 200` and `READY` after replacement.

### Infrastructure Removal

A Terraform destruction plan identified the three managed resources:

```text
Plan: 0 to add, 0 to change, 3 to destroy.
```

The saved plan was applied successfully:

```text
Apply complete! Resources: 0 added, 0 changed, 3 destroyed.
```

Terraform state was empty after removal. Independent Docker commands confirmed that the Assignment 10 container, image and network were absent.

Four application images from previous assignments remained available, demonstrating that the infrastructure removal was limited to the intended resources.

### Reproducing the Infrastructure

Prerequisites:

- Java 21 or later
- Maven
- Docker Desktop with its Linux container engine running
- Terraform 1.17.1 or a compatible version

From the project root:

```cmd
mvn package
terraform -chdir=terraform init
terraform -chdir=terraform validate
terraform -chdir=terraform plan
terraform -chdir=terraform apply
```

The retained Terraform configuration represents the final 768 MiB deployment on host port 8087.

After provisioning, the application is accessible at:

```text
http://localhost:8087
```

To remove the deployment:

```cmd
terraform -chdir=terraform destroy
```

Terraform will request confirmation before making changes when no saved execution plan is supplied.

### Implementation Analysis

Terraform replaces manual Docker resource creation with a declarative configuration that defines the intended infrastructure state.

During initial provisioning, Terraform created the application image, dedicated network and container. During modification, it identified the published-port change as requiring container replacement while retaining resources that did not need modification.

The final destruction operation removed only the resources managed by this Terraform configuration.

One limitation is that the local deployment requires Docker Desktop, a previously built application JAR and local Terraform state. Because the demonstration uses a single container, replacing it briefly interrupts application availability. A production deployment could improve availability through multiple application instances and a load balancer.

Terraform provider downloads, local state files, saved execution plans and generated application build output are excluded from source submission.

## Final Project – Integrated DevOps Release Lifecycle

The final project integrates the development, continuous integration, containerisation, security assessment, infrastructure provisioning, monitoring, profiling, and deployment capabilities established throughout the course into a cohesive release lifecycle.

### Release Architecture

The release lifecycle consists of the following stages:

1. Source control using Git and GitHub.
2. Automated compilation, unit testing, and packaging using Maven and GitHub Actions.
3. Docker container image construction.
4. Automated vulnerability scanning and security acceptance.
5. Release artefact publication and provenance recording.
6. Staging infrastructure provisioning using Terraform.
7. Functional testing, logging, workload monitoring, and JVM profiling.
8. Promotion of the qualified container image to Kubernetes.
9. Production validation, service load distribution, scaling, resilience testing, and declarative reconciliation.

The staging and production environments are logically separated within the local Docker Desktop infrastructure.

### Automated Security Assessment

The continuous integration workflow incorporates Anchore Grype to assess container vulnerabilities. A machine-readable security report is published as a workflow artefact.

The automated security acceptance policy rejects container releases containing critical vulnerabilities identified by the scanner as having an available fix.

Following the initial security assessment, the embedded Apache Tomcat dependency was upgraded to version 11.0.29.

| Severity | Before remediation | After remediation |
|---|---:|---:|
| Critical | 16 | 1 |
| High | 25 | 5 |
| Medium | 146 | 142 |
| Low | 14 | 13 |
| Total | 201 | 161 |

The remediation eliminated 40 vulnerability findings, including 15 critical and 20 high-severity findings. All eight automated tests passed following the dependency upgrade.

One critical finding remained without an available fix identified by the scanner. The attempted retrieval of Tomcat 11.0.30 from Maven Central was unsuccessful at the time of assessment. This finding represents a residual security risk rather than a resolved vulnerability.

### Qualified Release and Provenance

The application release used for staging and production was generated by GitHub Actions run `47737537300` from source revision `4c1ec0b`.

The qualified container image was published under the tag `cen4802-readiness:ci-19-1`.

Release provenance records the source revision, image tag, image identifier, and originating CI execution. The published container archive is retrieved and verified before deployment, rather than rebuilding the application independently for each environment.

The container configuration digest recorded in the CI archive was also verified against the image imported into the Kubernetes container runtime.

### Staging Infrastructure

The staging environment is defined in `terraform/staging/main.tf`.

Terraform provisions a dedicated Docker bridge network and application container using the verified release image identifier. The container has a memory allocation limit of 768 MiB and exposes the application locally at http://localhost:8088.

Staging acceptance includes:

- Valid and invalid API request verification.
- Application and file-based logging.
- Idle and active workload resource monitoring.
- Post-workload functional and container health verification.
- Java Flight Recorder profiling.
- Restoration of the standard, non-profiling configuration.
- Terraform infrastructure convergence verification.

Profiling can be enabled declaratively through the `enable_profiling` Terraform variable without rebuilding the qualified application image.

Generated Terraform state, execution plans, profiling recordings, and downloaded release artefacts are excluded from version control.

### Production Deployment

The production environment is defined in `k8s/production/release.yaml`.

The Kubernetes configuration establishes a dedicated namespace, an application Deployment, and a ClusterIP Service. The standard production configuration maintains two application replicas.

The qualified CI container image is imported into the Kubernetes container runtime and deployed without rebuilding it.

Production validation demonstrated:

- Successful deployment of both application replicas.
- Functional API and browser-based application access.
- Successful distribution of 100 service requests across both replicas, with 51 and 49 requests processed respectively.
- Horizontal scaling from two to three replicas.
- Automatic replacement of a deliberately deleted pod.
- Successful application functionality following recovery.
- Restoration of the original two-replica configuration.
- Declarative configuration convergence, verified using `kubectl diff`.

### Final Infrastructure Verification

The staging and production infrastructure definitions were committed under revision `9b5bc11`.

GitHub Actions run `47877177221` successfully processed this revision and published the following artefacts:

- `release-readiness-checker`
- `unit-test-reports`
- `container-security-report`
- `container-image`

The infrastructure revision is distinct from the qualified application revision deployed during the final project.

### Implementation Limitations

The production environment represents a locally hosted production simulation rather than a publicly accessible production service. Both environments share the same physical host, and the Kubernetes cluster consists of a single node.

Consequently, replica recovery and service load distribution demonstrate application-level resilience but do not establish physical host fault tolerance.

The security acceptance policy does not guarantee the absence of vulnerabilities. Residual findings require continued assessment and remediation as updated dependencies become available.

The completed implementation nevertheless demonstrates an integrated, reproducible DevOps release lifecycle incorporating automated quality gates, traceable release artefacts, declarative infrastructure, operational diagnostics, and orchestration.