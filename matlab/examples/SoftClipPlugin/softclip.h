#ifndef SOFTCLIP_H
#define SOFTCLIP_H

#ifdef __cplusplus
extern "C" {
#endif

void SoftClipProcess(const float *in, float *out,
          int frameSize, float drive, float mix);

#ifdef __cplusplus
}
#endif

#endif /* SOFTCLIP_H */
