#ifndef RESPONSIBLE_PROCESS_H
#define RESPONSIBLE_PROCESS_H

#include <sys/types.h>

// Returns the process macOS holds responsible for another one, such as the browser a web page's
// process belongs to. Part of libSystem, but missing from the SDK's headers.
pid_t responsibility_get_pid_responsible_for_pid(pid_t pid);

#endif
