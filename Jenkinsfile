// Build pipeline in Jenkins form. GitHub Actions (.github/workflows/ci.yml) is the pipeline that runs for this repo.
pipeline {
  agent { docker { image 'mcr.microsoft.com/dotnet/sdk:8.0' } }
  options { timestamps() }
  stages {
    stage('Tools') {
      steps { sh 'curl -fsSL https://deb.nodesource.com/setup_20.x | bash - && apt-get install -y nodejs' }
    }
    stage('Build and test') {
      steps { sh 'scripts/build.sh' }
    }
    stage('Archive') {
      steps {
        archiveArtifacts artifacts: 'artifacts/functions/**', fingerprint: true
        junit allowEmptyResults: true, testResults: 'TestResults/*.trx'
      }
    }
  }
}
