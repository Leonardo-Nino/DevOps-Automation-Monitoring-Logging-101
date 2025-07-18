import jenkins.model.*
import hudson.model.*

println "--> Triggering SeedJob on Jenkins startup..."

def instance = Jenkins.instance
def seedJob = instance.getItem("SeedJob")

if (seedJob) {
    seedJob.scheduleBuild2(0)
    println "--> SeedJob triggered successfully."
} else {
    println "--> SeedJob not found!"
}
