#include <stdint.h>
#include <notify.h>
// Negative results mean the API is absent or rejected the operation.
int AidenteReadLimit(void);
int AidenteSwitchLimit(int enabled);
int AidenteFullChargeOverride(void);
