multibranchPipelineJob('Multipass') {
  displayName('Multipass')
  description('Multibranch pipeline for infrastructure insight')
  branchSources {
    git {
      id('infra-source')
      remote('https://gitea.kood.tech/leonardonino/infrastructure-insight.git')
      credentialsId('Gitea-token')
    }
  }
  orphanedItemStrategy {
    discardOldItems {
      numToKeep(20)
    }
  }
  triggers {
    periodicFolderTrigger {
      interval('1m')
    }
  }
  factory {
    workflowBranchProjectFactory {
      scriptPath('Jenkinsfile')
    }
  }
}