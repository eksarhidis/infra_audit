#!/bin/bash

LOG_FILE="infra_audit.log"
log() {
	echo "$1" | tee -a "$LOG_FILE"
}
countOK=0
countFAIL=0
	system_check() {
		log "Uptime: $(uptime)"
		log ""
		log "Memory:"
		free -h | tee -a "$LOG_FILE"
		log ""
		log "Disk:"
		df -h | tee -a "$LOG_FILE"
		log ""
		checkSysF=$(systemctl --failed --no-legend | wc -l)
			if [ "$checkSysF" -eq 0 ]
			then
				log "Failed system-units: $checkSysF"
				log "Status: OK"
				countOK=$((countOK + 1))
			else
				log "Failed system-units: $checkSysF"
				log "Status: FAIL"
				countFAIL=$((countFAIL + 1))
			fi
		log "Listening TCP-ports:"
		ss -ltnp | tee -a "$LOG_FILE"
	}

	docker_check() {
		echo "Container name?"
		read CN
		echo "Host port?"
		read CP
		if [ -z "$CN" ]
		then
			log "Missing Container name"
			exit 2
		else
			log "Container: $CN"
		fi
		if [ -z "$CP" ]
		then
			log "Missing Host port"
			exit 2
		else
			log "Host port: $CP"
		fi
		checkCon=$(docker ps -a | grep "$CN")
			if [ -n "$checkCon" ]
			then
				log "Container find: OK"
					checkConR=$(docker ps | grep "$CN")
					countOK=$((countOK + 1))
						if [ -n "$checkConR" ]
						then
							log "Container run: OK"
								countOK=$((countOK + 1))
								checkPORT=$(ss -ltnp | grep ":$CP")
									if [ -n "$checkPORT" ]
									then
										log "Listening port: OK"
											checkHTTP=$(curl -s -o /dev/null -w "%{http_code}" "http://localhost:$CP")
											countOK=$((countOK + 1))
												if [ "$checkHTTP" != "000" ]
												then
													log "Response http: OK"
													log "HTTP-code: $checkHTTP"
													countOK=$((countOK + 1))
												else
													log "Response http: FAIL"
													countFAIL=$((countFAIL + 1))
												fi
									else
										log "Listening port: FAIL"
										countFAIL=$((countFAIL + 1))
									fi
						else
							log "Container run: FAIL"
							countFAIL=$((countFAIL + 1))
						fi
			else
				log "Container find: FAIL"
				countFAIL=$((countFAIL + 1))
			fi
	}

log ""
log "===== NEW AUDIT ====="
log "Date: $(date)"
log "Mode $1"

case "$1" in
	system)
		system_check
	;;
	docker)
		docker_check
	;;
	all)
		system_check
		docker_check
	;;
	*)
		log "Unknown mode"
		exit 2
	;;
esac


log "OK checks: $countOK"
log "Failed checks: $countFAIL"
if [ "$countFAIL" -eq 0 ]
then
	log "Final status: OK"
	exit 0
else
	log "Final status: WARNING"
	exit 1
fi
