#ifndef SMC_H
#define SMC_H

#include <stdint.h>

// The request/response layout of the AppleSMC user client. Apple does not document it.
// It is declared in C because the kernel expects C's struct padding, which Swift doesn't guarantee.

typedef struct {
    uint8_t major;
    uint8_t minor;
    uint8_t build;
    uint8_t reserved;
    uint16_t release;
} SMCVersion;

typedef struct {
    uint16_t version;
    uint16_t length;
    uint32_t cpuPowerLimit;
    uint32_t gpuPowerLimit;
    uint32_t memoryPowerLimit;
} SMCPowerLimits;

typedef struct {
    uint32_t dataSize;
    uint32_t dataType;
    uint8_t dataAttributes;
} SMCKeyInfo;

typedef struct {
    uint32_t key;
    SMCVersion version;
    SMCPowerLimits powerLimits;
    SMCKeyInfo keyInfo;
    uint8_t result;
    uint8_t status;
    uint8_t command;
    uint32_t data32;
    uint8_t bytes[32];
} SMCMessage;

_Static_assert(sizeof(SMCMessage) == 80, "AppleSMC expects an 80-byte message");

#endif
