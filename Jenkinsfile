def architectures = (env.ARCHITECTURES ?: 'amd64').split(',') as List

def repositories = (env.REPOSITORIES ?: 'trixie').split(',') as List

def jobs = [:] // dynamically populated later on

def credentialsId = 'buildbot'

def packageServerIp = '172.30.0.60'

void buildKernel(String repository, String architecture, String upload, String buildDir, String packageServerIp, String credentialsId) {
  sshagent (credentials:[credentialsId]) {
    sh "docker pull untangleinc/ngfw:${repository}-build-multiarch"
    sh "PKGTOOLS_COMMIT=origin/${env.BRANCH_NAME} docker-compose -f ${buildDir}/docker-compose.build.yml run pkgtools"
    sh "REPOSITORY=${repository} ARCHITECTURE=${architecture} PACKAGE_SERVER_IP=${packageServerIp} VERBOSE=1 UPLOAD=${upload} docker-compose -f ${buildDir}/docker-compose.build.yml run build"
  }
}

pipeline {
  agent none

  parameters {
    string(name: 'REPOSITORIES', defaultValue: 'trixie', description: 'Comma-separated list of repositories to build (e.g. bullseye, bookworm, trixie)')
    string(name: 'ARCHITECTURES', defaultValue: 'amd64', description: 'Comma-separated list of architectures to build (e.g. amd64, arm64, amd64,arm64)')
    string(name: 'NODE_LABEL', defaultValue: 'docker', description: 'Jenkins node label to run builds on (e.g. docker, aws-build-03)')
  }

  stages {
    stage('Build') {
      steps {
        script {
          for (repository in repositories) {
            // The Trixie Untangle kernel currently supports amd64 only.
            if (repository == 'trixie' && architectures.any { it != 'amd64' }) {
              error('The Trixie kernel build supports amd64 only; select ARCHITECTURES=amd64.')
            }
            for (architecture in architectures) {
              def arch = "${architecture}" // FIXME: cmon now
              def repo = "${repository}" // FIXME: cmon now
	      def name = "${arch}/${repo}"

              jobs[name] = {
                node(env.NODE_LABEL ?: 'docker') {
		  stage(name) {
                    def upload = "scp"
                    def buildDir = "${env.HOME}/build-ngfw_kernels-${env.BRANCH_NAME}-${arch}-${env.BUILD_NUMBER}"

                    dir(buildDir) {
                      checkout scm

                      buildKernel(repo, arch, upload, buildDir, packageServerIp, credentialsId)
		    }
		  }
                }
              }
            }
          }

          parallel jobs
        }
      }
    }
  }
}
