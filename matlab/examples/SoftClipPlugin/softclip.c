#include <stddef.h>
#include <math.h>
#include "softclip.h"

void SoftClipProcess(const float *in, float *out,
           int frameSize, float drive, float mix)
{
    if (in != NULL && out != NULL)
    {
        for (int i = 0; i < frameSize; i++)
        {
            float wet = tanhf(drive * in[i]);
            out[i] = mix * wet + (1.0f - mix) * in[i];
        }
    }
}
