Initially, I set the value of `snr_in_dB` to -5, and later on, during ***Phase 3: Multi-Aircraft RADAR Simulator, Matched Filter, and Tracking***, I changed it to +3.

### Why change `snr_in_dB` from `-5` to `3`?
At +3 dB relative to Aircraft 1, Aircraft 2 starts buried below noise at -2.1 dB and far-away Aircraft 3 starts deeply buried at -14.2 dB. After matched filtering ($+15.7\text{ dB}$) and 64-pulse Doppler integration ($+16.8\text{ dB}$), Aircraft 3 climbs to roughly +18.3 dB, giving 100% reliable tracking across all 11 frames with zero false alarms. (In Phase 4, we will sweep SNR all the way down to -10 dB to show the exact breaking point!)
