#include "../Tars_c.h"
#include <assert.h>

/* Compile with both -fsigned-char and -funsigned-char. */
int main(void) {
    TarsInputStream *in = TarsInputStream_new();
    assert(in);
    for (int value = -128; value <= 127; ++value) {
        const char packet[] = {0, (char)value, 0x10, (char)value, 0x20, (char)value};
        Short s;
        Int32 i;
        Int64 l;
        assert(!TarsInputStream_setBuffer(in, packet, sizeof(packet)));
        assert(!TarsInputStream_readShort(in, &s, 0, 1) && s == value);
        assert(!TarsInputStream_readInt32(in, &i, 1, 1) && i == value);
        assert(!TarsInputStream_readInt64(in, &l, 2, 1) && l == value);
    }
    TarsInputStream_del(&in);
    return 0;
}
