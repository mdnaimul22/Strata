# Strata-Relic পূর্ণাঙ্গ বিশ্লেষণ: ৩৭ ফাইলের প্যাচ এবং `stock_vs_custom` ব্রেকডাউন

> **উৎস ও যাচাইকরণ:** এই বিশ্লেষণটি `/home/asad/strata/strata-relic` রিপোজিটরির সম্পূর্ণ **৩৭ ফাইলের প্যাচ** (`patches/custom-strata-vs-v0.2.37.patch`, `2,213` সংযোজন / `295` বিয়োজন), ১-লাইনের Linux GCC ফিক্স (`patches/linux-gcc-build-fix.patch`), সমস্ত কনফিগ ফাইল (`configs/*.json`), এবং `benchmarks/stock_vs_custom`, `benchmarks/tundra_vs_strata0244_vs_relic` ও `benchmarks/linux_rtx3060`-এর কাঁচা JSON/CSV রিসিট সরাসরি বর্তমান স্টক **Strata `v0.2.44` (engine `0.1.96`)** সোর্স কোডের সাথে মিলিয়ে তৈরি করা হয়েছে।

---

## ১. এক নজরে মূল সিদ্ধান্ত (Executive Verdict)

KyokoTanaami-এর [`strata-relic`](https://github.com/KyokoTanaami/strata-relic/) রিপোজিটরিতে দাবি করা হয়েছে যে স্টক Strata-এর তুলনায় কাস্টম ইঞ্জিন প্যাচ দিয়ে **Qwen4-35B-A3B** (GSQ-RCO `IQ3_XXS`) মডেলে RTX 3060 12 GB কার্ডে অনেক বেশি `tok/s` পাওয়া যাচ্ছে (`102.34 -> 160.83 tok/s`, অর্থাৎ **+57.2%**; অথবা ম্যাচড কনফিগে `114.59 -> 160.83 tok/s`, অর্থাৎ **+40.4%**)।

### আসল কাহিনীটা ১০০% পরিষ্কার ভাষায়:

1. **স্পিডআপটা ভুয়া বা জালিয়াতি নয় — এটি ১০০% বাস্তব এবং সত্যিকারের নিরেট CUDA/C++ সিস্টেমস ইঞ্জিনিয়ারিং।** এমনকি কোয়ালিটি নষ্ট করে দ্রুত করার কোনো "চিট" (যেমন `--use_fast_math` বা `/fp:fast`) এতে নেই; বরং প্যাচটি স্টক Strata-এর ১৮টি `--use_fast_math` ইউনিটকে **০-তে নামিয়ে এনেছে** এবং পুরোপুরি `STRATA_EXACT=1` + বিট-এক্স্যাক্ট AVX2/CUDA কার্নেল বজায় রেখেছে।
2. **কিন্তু হেডলাইনের `+57.2%` / `+40.4%` কোনো "একটা ম্যাজিক কার্নেল"-এর ফল নয়।** এটি **৬টি ভিন্ন স্তরের সম্মিলিত প্রভাব**:
   - **স্তর ১ (কনফিগ + ড্রাফটার বদল — প্যাচের বাইরে):** স্টক ডিফল্ট (`RadixArk`, INT8 KV, 960 MiB রিজার্ভ) থেকে শুধু `Dari BF16` (`conf 0.45`) + `Q4_0` KV + 480 MiB রিজার্ভে গেলে কোনো কোড প্যাচ ছাড়াই **+12.0% pooled (+19.2% ex-copy)** বাড়ে।
   - **স্তর ২ (Wide-Copy ৬৪-টোকেন স্ট্রিক — সবচেয়ে বড় হেডলাইন বুস্ট):** `STRATA_DF2_CONFIRM_COPY=1` কপি/এডিট প্রম্পটে স্পেকুলেটিভ উইন্ডো `~5.5` থেকে বাড়িয়ে `32–64` টোকেনে নিয়ে যায় (`159.98 -> 420.93 tok/s`, **+163%**)। বেঞ্চমার্কের ২৫% টোকেন কপি হওয়ায় **মোট সময় সাশ্রয়ের ৪৪%-ই আসে শুধু এই এক ফিচার থেকে!**
   - **স্তর ৩ (DFlash2 থেকে ~350–590 MiB VRAM সাশ্রয় -> +529 বেশি GPU এক্সপার্ট স্লট):** `STRATA_DF2_INDEXED_BOOKS=1` ও `STRATA_DF2_INDEXED_HEAD=1` ড্রাফটারের ডুপ্লিকেট হেড এবং ফুল BF16 কোডবুক VRAM থেকে সরিয়ে নেয়। ফলে RTX 3060 12 GB-তে **৬,২২০-এর বদলে ৬,৭৪৯টি এক্সপার্ট VRAM-এ ধরে**, যা CPU এক্সপার্ট মিস অনেক কমিয়ে দেয়।
   - **স্তর ৪ (ভেরিফিকেশন পাইপলাইন + CPU/GPU ওভারল্যাপ + স্টকের ৩৭টি অপ্ট-ইন ফ্ল্যাগ):** `STRATA_WIDE_DISPATCH=1`, `STRATA_DF2_NARROW_TREE=1`, `STRATA_DF2_PROMPT_ROUTES=1` এবং স্টক Strata-তেই আগে থেকে থাকা ৩৭টি অপ্ট-ইন এনভায়রনমেন্ট ফ্ল্যাগ (যেগুলো স্টক `S1` রানে চালু করা হয়নি, কিন্তু Relic `R0` রানে চালু ছিল)।
   - **স্তর ৫ (Windows-only RAM/SSD/Shadow মেমরি ট্রিকস):** `--ple-ram-heads`, `STRATA_RESIDENT_SHADOW_MB`, `STRATA_PROMOTION_SHADOW`, `STRATA_RANKED_RAM`, `STRATA_SERVE_TIMER` — এগুলো **কেবল Windows-এ চলে, Linux-এ সম্পূর্ণ নিষ্ক্রিয় (`#ifdef _WIN32`)।**
   - **স্তর ৬ (বিট-এক্স্যাক্ট CPU/GPU মাইক্রো-কার্নেল):** AVX2 `IQ3_S`, `sm_86` পেয়ার্ড `Q8_0` ডাউন/MMVQ, এবং `Q6_K` টেনসর কোর `ncols >= 8`। ড্রাফটিং ছাড়া বিশুদ্ধ প্লেইন ডিকোডে এগুলোর সম্মিলিত ইঞ্জিন গেইন **+3.38%** (`83.17 -> 85.99 tok/s`)।
3. **প্ল্যাটফর্মভেদে আসল লাভের পার্থক্য বিরাট:**
   - **Windows (RTX 3060 12 GB + 24 GB RAM + SATA SSD, `R0` vs স্টক `v0.2.44` `S1`):** `+34.7%` pooled (`+21.4%` ex-copy, `+163.1%` copy); RAM হেডস সহ (`R1`) `+39.3%` pooled (`+25.7%` ex-copy)।
   - **Linux (RTX 3060 12 GB + 16 GB RAM, `muazkadan`-এর স্বাধীন টেস্ট, স্টক `v0.2.44` + Dari-এর বিপরীতে):** সাধারণ কাজে (Code/Story/Explanation) মাত্র **`+6.0%`** (`107.1 -> 113.5 tok/s`), তবে Edit/Copy কাজে **`+87.1%`** (`180.5 -> 337.7 tok/s`)।

---

## ২. `stock_vs_custom` ব্রেকডাউন: `79.39` থেকে `160.83 tok/s`-এর পূর্ণাঙ্গ হিসাব

টেস্ট স্যুটে ছিল ১টি ৮-টোকেন ওয়ার্মআপ এবং **১৬টি স্কোর করা রিকোয়েস্ট** (৪টি স্যাম্পলিং মোড `M1..M4` × ৪টি টাস্ক: `Code`, `Prose`, `Research`, `Wide Copy`, মোট `7,168` টোকেন, সিড `73140`, `32K` কনটেক্সট, SC117 `GSQ-RCO IQ3_XXS` ট্রাঙ্ক, `Q5_1` Engram)। হার্ডওয়্যার: **RTX 3060 12 GB + Ryzen 5 3600 + 24 GB DDR4 (3×8 GB) + SATA SSD (Windows 11)**।

### ২.১ `benchmarks/stock_vs_custom`-এর ৬টি কনফিগারেশন

| # | কনফিগারেশন (ইঞ্জিন) | Pooled tok/s | All Ex-Copy (`noWide`) | Mode 2 Ex-Copy (`m2nw`) | Code | Prose | Research | Wide Copy | GPU Slots | ms/step | Acc/step |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 1 | Stock `v0.2.37` plain (`0.1.89`, ডিফল্ট) | **79.39** | 77.12 | 77.10 | 77.34 | 77.07 | 76.97 | 87.04 | 6,328 | 12.60 | 0.000 |
| 2 | Custom `0.1.83` plain (টিউনড কনফিগ) | **86.55** (+9.0%) | 86.52 (+12.2%) | 87.52 (+13.5%) | 84.92 | 88.07 | 86.63 | 86.64 | **7,147** (+819) | 11.55 | 0.000 |
| 3 | Stock `v0.2.37` + RadixArk (`0.1.89`, ডিফল্ট) | **102.34** | 88.69 | 87.56 | 103.08 | 78.56 | 87.77 | 190.11 | 5,899 | 25.28 | 1.587 |
| 4 | Stock `v0.2.37` + Dari BF16 (`0.1.89`, ম্যাচড) | **114.59** (+12.0%) | 105.76 (+19.2%) | 106.59 (+21.7%) | 119.39 | 97.26 | 102.99 | 152.80 | 6,313 (+414) | 22.44 | 1.571 |
| 5 | Custom `0.1.83` + Dari BF16 (ডেভ বিল্ড) | **157.96** (+37.9% vs #4) | 132.27 (+25.1%) | 125.53 (+17.8%) | 156.95 | 119.67 | 125.73 | 378.60 | 6,605 (+292) | 18.15 | 1.867 |
| 6 | **Patched `v0.2.37` (`0.1.89`, ৩৭ ফাইল) + Dari** | **160.83** (**+40.4%** vs #4, **+57.2%** vs #3) | **134.55** (**+27.2%** vs #4, **+51.7%** vs #3) | **127.45** (+19.6% vs #4) | **157.44** | **121.74** | **129.36** | **388.44** (+154% vs #4) | **6,749** (+436 vs #4, +850 vs #3) | **18.01** | **1.897** |

*(দ্রষ্টব্য: সারি ৬-এর `Code`, `Prose`, `Research` এবং `m2nw` সংখ্যাগুলো `patches/PATCH_NOTES.md`-এর ১৬টি রিকোয়েস্টের সরাসরি `decode_ms` ও টোকেন কাউন্ট থেকে নিখুঁতভাবে হিসাব করা।)*

#### `stock_vs_custom`-এ ৩টি গুরুত্বপূর্ণ সূক্ষ্ম বিষয় যা না দেখলে ভুল ধারণা হয়:

1. **সারি ১ বনাম সারি ২ (`stock_plain` vs `custom_plain`) "Apples-to-Apples" নয়:**
   - `stock_plain` চলেছে স্টক ডিফল্টে (`INT8 KV`, `4096` prefill, `960 MiB` VRAM reserve) -> মাত্র `6,328` GPU এক্সপার্ট স্লট।
   - `custom_plain` চলেছে টিউনড প্রোফাইলে (`Q4_0 KV` 16K রেসিডেন্ট, `2048` prefill, `480 MiB` VRAM reserve + RAM হেডস) -> **`7,147` GPU স্লট (+819 বেশি!)**।
   - তাই প্লেইন ডিকোডে `+9.0%` / `+13.5%` গেইনের বড় অংশই এসেছে **KV ক্যাশ ও রিজার্ভ কনফিগ** থেকে, শুধু ইঞ্জিন প্যাচ থেকে নয়।
2. **সারি ৩ বনাম সারি ৪ (`102.34 -> 114.59 tok/s`):**
   - কোনো কোড প্যাচ না দিয়েই, শুধু ড্রাফটার `RadixArk (0.35, Q4_0 selector)` বদলে `Dari BF16 (0.45)` এবং `Q4_0 KV + 480 MiB reserve` ব্যবহার করায় স্পিড `+12.0%` pooled এবং **`+19.2%` ex-copy** বেড়েছে। অর্থাৎ `+57.2%` হেডলাইনের বড় একটা অংশ ড্রাফটার ও কনফিগ টিউনিং।
3. **কলামের নাম বিভ্রান্তি:**
   - `stock_vs_custom/SUMMARY.md`-এ `"Code/Prose/Research tok/s"` কলামটি আসলে কেবল **Mode 2 (`m2nw`)**-এর রেজাল্ট (`127.45`), সব মোডের গড় নয়; সব মোডের নন-কপি গড় হলো `"All non-copy tok/s"` (`noWide = 134.55`)।

---

### ২.২ সবচেয়ে নির্ভুল নিয়ন্ত্রিত তুলনা: স্টক `v0.2.44` বনাম Relic (`tundra_vs_strata0244_vs_relic`)

অরিজিনাল `stock_vs_custom`-এর কনফিগ অমিল দূর করার জন্য Kyoko পরে একই Windows সেশনে **হুবহু একই CLI ফ্ল্যাগ, একই Dari BF16 (`0.45`), একই `Q4_0` KV (`16K`), এবং একই `0` RAM হেডস (১০০% SATA SSD)** দিয়ে নতুন স্টক **Strata `v0.2.44` (`0.1.94`)**, **Tundra `v0.1.0` (`0.1.95`)** এবং **Relic (`0.1.89`)** রান করেছেন:

| আর্ম | ইঞ্জিন | RAM Heads | GPU Slots | Pooled tok/s | Ex-Copy tok/s | Code | Prose | Research | Wide Copy | ms/step | Acc/step |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| **`SP` (Plain)** | Stock `v0.2.44` (`0.1.94`) | 0 | 6,817 | 83.17 | 82.83 | 81.75 | 83.95 | 82.82 | 84.22 | 12.02 | 0.000 |
| **`RP` (Plain)** | Relic `v0.2.37` (`0.1.89`) | 0 | 7,059 (+242) | **85.99** (**+3.38%**) | 85.84 (+3.63%) | 84.60 | 87.33 | 85.64 | 86.42 | 11.63 | 0.000 |
| **`S1` (Dari)** | Stock `v0.2.44` (`0.1.94`) | 0 | 6,220 | 117.29 | 107.71 | 110.89 | 98.11 | 115.72 | 159.98 | 21.70 | 1.545 |
| **`T1` (Dari)** | Tundra `v0.1.0` (`0.1.95`) | 0 | 6,220 | 119.79 | 109.30 | 125.75 | 97.18 | 107.70 | 166.71 | 21.08 | 1.525 |
| **`R0` (Dari, SSD)** | Relic `v0.2.37` (`0.1.89`) | 0 | **6,749 (+529)** | **158.01** (**+34.71%** vs `S1`) | **130.76** (**+21.40%**) | **150.54** (+35.8%) | **119.15** (+21.5%) | **126.44** (+9.3%) | **420.93** (**+163.1%**) | **17.95** (-17.3%) | **1.836** |
| **`R1` (Dari, Auto RAM)** | Relic `v0.2.37` (`0.1.89`) | 6 | **6,749 (+529)** | **163.37** (**+39.29%** vs `S1`) | **135.35** (**+25.66%**) | **158.68** (+43.1%) | **121.70** (+24.1%) | **130.22** (+12.5%) | **422.23** (**+163.9%**) | **17.95** (-17.3%) | **1.933** |

#### সময় সাশ্রয়ের নিখুঁত ব্যবচ্ছেদ (`S1` -> `R0`, ০ RAM হেডস):

`S1`-এর মোট ডিকোড সময় ছিল **`61,113.4 ms`**, যা `R0`-এ নেমে এসেছে **`45,340.2 ms`**-এ — মোট **`15,773.2 ms` সাশ্রয়**:

| অংশ | টোকেন শেয়ার | `S1` সময় (ms) | `R0` সময় (ms) | সাশ্রয়কৃত সময় (ms) | মোট সাশ্রয়ের % | স্পিড পরিবর্তন |
|---|---:|---:|---:|---:|---:|---:|
| **Non-Copy (Code + Prose + Research)** | ৭৫% (5,376) | 49,912.0 | 41,083.0 | **8,829.0 ms** | **56.0%** | `107.71 -> 130.76` (**+21.40%**) |
| **Wide Copy (৪টি কপি প্রম্পট)** | ২৫% (1,792) | 11,201.4 | 4,257.2 | **6,944.2 ms** | **44.0%** | `159.98 -> 420.93` (**+163.12%**) |
| **সর্বমোট (Pooled)** | ১০০% (7,168 / 7,164) | **61,113.4** | **45,340.2** | **15,773.2 ms** | **100%** | `117.29 -> 158.01` (**+34.71%**) |

- লক্ষ করুন: `S1`-এর নন-কপি স্পিড (`107.71`) একবিন্দুও না বদলে **শুধু Wide Copy** `159.98 -> 420.93` করলেই Pooled স্পিড `117.29 -> 132.33 tok/s` (**+12.8%**) হয়ে যেত! কারণ `S1`-এ `--lookup-max-t 64` থাকা সত্ত্বেও `DraftPolicy` প্রতি স্টেপে গড়ে মাত্র `5.51` টোকেন অফার করেছে (**৩৬৩ স্টেপ**), যেখানে `R0` অফার করেছে গড়ে `32.07` টোকেন (অ্যাকসেপ্ট `28.87`/স্টেপ, মাত্র **৬০ স্টেপ**)।
- অন্যদিকে **Non-Copy-তে `+21.40%` (`8.83 সেকেন্ড` সাশ্রয়)** পুরোপুরি বাস্তব! বিশেষত `Code`-এ অ্যাকসেপ্টেন্স প্রায় একই (`1.83 -> 1.88`) থাকলেও **প্রতি স্টেপের ল্যাটেন্সি `25.53 ms` থেকে নেমে `19.11 ms` (-25.1%)** হয়ে গেছে। এর মূল কারণ: `+529` অতিরিক্ত GPU এক্সপার্ট স্লট (`6,220 -> 6,749`), `STRATA_WIDE_DISPATCH=1`, `STRATA_DF2_PROMPT_ROUTES=1`, `STRATA_RESIDENT_SHADOW_MB=1024`, `STRATA_RANKED_RAM=1`, এবং স্টকের ৩৭টি অপ্ট-ইন এনভায়রনমেন্ট ফ্ল্যাগ।

---

### ২.৩ স্বাধীন Linux RTX 3060 ডেটা (`benchmarks/linux_rtx3060/SUMMARY.md`)

`muazkadan` নামের একজন স্বাধীন কন্ট্রিবিউটর **Linux (CachyOS, Ryzen 5 5500, 16 GB RAM, RTX 3060 12 GB, 65K context, `--ple-ram-heads 0`)**-এ স্টক Strata `0.2.44`-এর সাথে `strata-relic` তুলনা করেছেন:

| ওয়ার্কলোড | Strata `0.2.44` (ডিফল্ট DFlash2) | Strata `0.2.44` (Dari) | Patched Relic (Dari) | Relic vs `0.2.44` (Dari) |
|---|---:|---:|---:|---:|
| Code | 119.4 | 121.7 | **127.8** | +5.0% |
| Story | 100.0 | 96.9 | **104.7** | +8.0% |
| Explanation | 106.0 | 105.8 | **111.2** | +5.1% |
| **উপরের ৩টি Pooled (Non-Copy)** | 107.8 | 107.1 | **113.5** | **+6.0%** |
| **Edit (একটা নাম বদলে ফাইল রিটার্ন)** | 182.4 | 180.5 | **337.7** | **+87.1%** |
| 19.9K প্রম্পটের পর ডিকোড | 94.8 | 92.8 | **96.3** | +3.8% |
| 19.9K প্রম্পট TTFT (কম ভালো) | **9.8 s** | 10.2 s | 11.4 s | -11.8% (স্লো) |

**Linux-এ নন-কপি গেইন `+21.4%` থেকে কমে `+6.0%` হয়ে যাওয়ার কারণ:** Linux-এ প্যাচের সব Windows-only মেমরি ও শ্যাডো ফিচার (`--ple-ram-heads`, `STRATA_RANKED_RAM`, `STRATA_RESIDENT_SHADOW_MB`, `STRATA_PROMOTION_SHADOW`, `STRATA_SERVE_TIMER`) **সম্পূর্ণ বন্ধ থাকে**। তাছাড়া এখানে স্টক `0.2.44` ব্যবহার করেছিল INT8 KV আর Relic ব্যবহার করেছিল Q4_0 KV ও `T<=64` উইন্ডো।

---

## ৩. ৩৭ ফাইলের প্যাচের ৮টি কারিগরি স্তম্ভ (Deep Technical Dissection)

প্যাচটি তৈরি করা হয়েছে স্টক **Strata `v0.2.37` (commit `7c98495a`, engine `0.1.89`)**-এর ওপর (`+2,213 / -295` লাইন, `37` ফাইল)। আমরা বর্তমান স্টক **Strata `v0.2.44` (`0.1.96`)** সোর্স ট্রিতে গ্রেপ করে নিশ্চিত হয়েছি: **এই ৩৭ ফাইলের কোনো নতুন ফিচারই এখনো স্টক `v0.2.44`-এ মার্জ হয়নি।**

প্যাচের পুরো কাজকে ৮টি সুস্পষ্ট স্তম্ভে ভাগ করা যায়:

### স্তম্ভ ১: DFlash2 VRAM কম্প্রেশন ও ডায়নামিক কনটেক্সট ভোক্যাবুলারি
- **ফ্ল্যাগ:** `STRATA_DF2_INDEXED_BOOKS=1`, `STRATA_DF2_INDEXED_HEAD=1`, `STRATA_DF2_CTX_ROWS=1024`
- **ফাইল:** `include/strata/core/dflash2.hpp`, `include/strata/kernels/dflash2.hpp`, `include/strata/kernels/native_mmvq.hpp`, `include/strata/kernels/tree_verify_kernels.hpp`, `src/core/dflash2.cpp`, `src/kernels/cuda/dflash2.cu`, `src/kernels/cuda/tree_verify_kernels.cu`, `src/kernels/cuda/native_mmvq.cu`, `src/program/generate.cpp`
- **কীভাবে কাজ করে:**
  1. **Indexed Selector Books (`Df2Book`):** Dari BF16 ড্রাফটারের `predecessor_codebook` ও `successor_codebook` মিলে VRAM-এ প্রায় **~242.5 MiB** (`2 × 248,320 × 256 × 2 B`) জায়গা নেয়। প্যাচটি পুরো BF16 বই দুটিকে পিনড জিরো-কপি হোস্ট RAM-এ (`cudaHostAllocMapped`) রাখে এবং শুধুমাত্র ড্রাফট ভোক্যাবুলারির "হট" সারিগুলো (`hot_books_`) + একটা `int32` ইনডেক্স টেবিল VRAM-এ রাখে। কোনো টোকেন হট টেবিলে না থাকলে `selector_row()` সরাসরি জিরো-কপি হোস্ট মেমরি থেকে পড়ে নেয়।
  2. **Indexed Q6_K Draft Head (`native_mmvq_il_indexed`):** স্টক Strata ড্রাফটারের জন্য `lm_head`-এর প্রুন করা সারিগুলো আলাদা `dhead_` বাফারে VRAM-এ ডুপ্লিকেট করে (~170–220 MiB খরচ)। প্যাচটি এই ডুপ্লিকেট কপি সম্পূর্ণ বাদ দিয়ে `native_mmvq_il_indexed` কার্নেলের মাধ্যমে টার্গেট মডেলের VRAM-এ আগে থেকেই থাকা মূল `Q6_K` `lm_head` থেকে `row_map[r]` (`dvocab_`) দিয়ে সরাসরি সারি পড়ে! *(শর্ত: কেবল `sm_86`, `il_cc() == 861`, `Q6_K`, `N == 2048`।)*
  3. **Dynamic Context Rows (`STRATA_DF2_CTX_ROWS=1024`):** স্ট্যাটিক ড্রাফট ভোক্যাবুলারির বাইরে থাকা প্রম্পট ও আউটপুটের সাম্প্রতিক সর্বাধিক ১,০২৪টি টোকেনকে (`ctx_note`, `ctx_flush`) ডায়নামিকভাবে `dvocab_`-এ যুক্ত করে দেয় এবং অব্যবহৃত স্লটগুলো (`-1`) `topk_part_kernel`-এ `-INFINITY` দিয়ে মাস্ক করে। এতে কোড/বিরল টোকেনে ড্রাফট অ্যাকসেপ্টেন্স বাড়ে।
- **প্রভাব:** একাই **~350–590 MiB VRAM** বাঁচিয়ে ১২ GB কার্ডে **+529টি অতিরিক্ত GPU এক্সপার্ট স্লট** (`6,220 -> 6,749`, মোট ১০,২৪০ এক্সপার্টের `60.7% -> 65.9%`) ফিট করায়। **এটি নন-কপি স্পিড বাড়ানোর সবচেয়ে বড় বাস্তব ইঞ্জিন জয়।**

### স্তম্ভ ২: Wide-Copy কনফার্মেশন ও ৬৪-টোকেন স্ট্রিক
- **ফ্ল্যাগ:** `STRATA_DF2_CONFIRM_COPY=1`
- **ফাইল:** `src/program/generate.cpp`
- **কীভাবে কাজ করে:**
  - সাফিক্স ড্রাফটার যখন প্রম্পট বা আগের আউটপুটের সাথে ম্যাচ পায় (`match >= 7`, `count >= 7`), তখন প্রথমবারই অন্ধভাবে বড় উইন্ডো না দিয়ে DFlash2-এর প্রথম ১টি (যদি `match >= 16 && count >= 16`) বা ২টি টোকেনের সাথে মিলিয়ে কনফার্ম করে।
  - মিললে ১৬-টোকেন সাফিক্স উইন্ডো ভেরিফাই করে (`from_sfx = true`)। পুরো উইন্ডো অ্যাকসেপ্ট হলে (`a == T - 1`) `copy_extended = true` সেট হয়।
  - এরপর `defer_df2()` **পরের ধাপের DFlash2 ড্রাফটার কল সম্পূর্ণ স্কিপ করে** সরাসরি **৬৪-টোকেন পর্যন্ত** সাফিক্স উইন্ডো ভেরিফাই করতে থাকে (টার্গেট মডেল প্রতি টোকেন আগের মতোই এক্স্যাক্ট ভেরিফাই করে)। আংশিক অ্যাকসেপ্ট হলে বা ম্যাচ হারালে সঙ্গে সঙ্গে `copy_extended = false` হয়ে ড্রাফটারে ফিরে আসে; খারাপ মিস হলে (`2*a < T-1`) ২–৪ রাউন্ড `copy_cooldown` চালু হয়।
- **প্রভাব:** কপি/এডিট ওয়ার্কলোডে **+163%** (`159.98 -> 420.93 tok/s`)। কোডিং এজেন্টে ফাইল এডিট/রিফ্যাক্টর করার সময় অসাধারণ কাজ করে; সম্পূর্ণ নতুন প্রোজ/রিজনিং লেখার সময় শূন্য প্রভাব।

### স্তম্ভ ৩: ওয়াইড ডিসপ্যাচ, ডিরেক্ট CPU-মিস ওভারল্যাপ ও আলাদা PLE সিগন্যাল
- **ফ্ল্যাগ:** `STRATA_WIDE_DISPATCH=1` (+ `STRATA_VERIFY_DEVICE_HITS=1`, `STRATA_MOE_SH9=1`, `STRATA_IQ3_SH9=1`, `STRATA_GDN_W64_PIPE=14`, `STRATA_SH_Q8_REUSE=1`)
- **ফাইল:** `include/strata/core/wide_dispatch.hpp`, `include/strata/core/verify.hpp`, `src/core/verify.cpp`, `src/kernels/cuda/mapped_expert_rows.cuh`, `src/kernels/cuda/iq_kernels.cu`, `src/kernels/cuda/verify_kernels.cu`, `src/core/expert_source.cpp`
- **কীভাবে কাজ করে:**
  1. **ফিউসড `plan_and_publish` (`T <= 8`, `sm_86`):** একটি মাত্র ২৫৬-থ্রেড CUDA কার্নেল (`dispatch_resident_rows`) একইসাথে এক্সপার্ট রাউটিং আইডি হোস্ট রিং-এ পাবলিশ করে এবং VRAM-এ থাকা রেসিডেন্ট এক্সপার্টগুলোর গ্রুপ প্ল্যান তৈরি করে। যদি কোনো লেয়ারে **একটিও CPU মিস না থাকে**, তাহলে `host_x` অ্যাক্টিভেশন কপিই করে না!
  2. **ডিরেক্ট রেসিডেন্ট রাইট + `collect_missing`:** রেসিডেন্ট GPU এক্সপার্টগুলো সরাসরি তাদের চূড়ান্ত `parts_out` স্লটে আউটপুট লেখে। `collect_missing` শুধু যেই রাউটগুলো CPU মিস হয়েছে কেবল তাদের জন্য হোস্ট ফ্ল্যাগ `*done` স্পিন-ওয়েট করে; কোনো লেয়ারে মিস না থাকলে CPU-এর জন্য অপেক্ষাই করে না।
  3. **ওয়াইড উইন্ডো (`T = 12, 16, 32, 64`):** `T > 8`-এ হোস্ট প্ল্যান + `collect_host_plan` (`copy_nonresident`) ব্যবহার করে যাতে ওয়াইড কপি উইন্ডোতেও GPU রেসিডেন্ট ও CPU মিস ওভারল্যাপ করে। পাশাপাশি `native_expert_grouped_sh9` (শেয়ার্ড এক্সপার্ট ফিউশন) `T <= 8` থেকে বাড়িয়ে `T <= 24` পর্যন্ত (অর্থাৎ `12` ও `16` উইন্ডোতেও) চালু করে।
  4. **আলাদা PLE সিগন্যাল (`h_flag_ + ple_signal`):** স্টকে Layer 0-এর CPU এক্সপার্ট শেষ হওয়ার পর PLE (Engram) গ্যাদার শেষ না হওয়া পর্যন্ত `*flag = 1` দেওয়া হতো না। প্যাচটি Layer 0 CPU এক্সপার্ট শেষ হওয়ামাত্র `*flag = 1` দিয়ে দেয় (ফলে GPU Layer 0 কম্বাইন সাথে সাথে চলতে পারে) এবং Layer 1-এ `m_flag_ + ple_signal` আলাদা ফ্ল্যাগে PLE-র জন্য অপেক্ষা করে।
- **সীমাবদ্ধতা:** `wide_dispatch()` হার্ডকোড করা **`major == 8 && minor == 6` (`sm_86`)** এবং `n_expert == 256, k == 8, n_embd == 2048` (অর্থাৎ Qwen4-35B-A3B জ্যামিতি)-র জন্য।

### স্তম্ভ ৪: ন্যারো ট্রি ও স্যাম্পলড প্রিফিক্স সিলেকশন
- **ফ্ল্যাগ:** `STRATA_DF2_NARROW_TREE=1`
- **ফাইল:** `include/strata/core/dflash2.hpp`, `src/core/dflash2.cpp`, `src/core/verify.cpp`, `src/program/generate.cpp`
- **কীভাবে কাজ করে:**
  - **গ্রিডি রিকোয়েস্টে:** ট্রি ড্রাফটিং বন্ধ করে লিনিয়ার প্রপোজাল চালায় (কম ওভারহেড)।
  - **স্যাম্পলড রিকোয়েস্টে:** GPU-তে আলাদা `df2_select_tree16` কার্নেল চালানোর বদলে, `select_pair` আগেই যে ১৬×১৬ শর্টলিস্ট স্কোর বের করেছে তা হোস্টে কপি করে CPU-তে `T <= 8` Bayes-optimal ট্রি তৈরি করে। তারপর প্রতি-রিকোয়েস্ট অনলাইন ল্যাটেন্সি EMA (`row_ms[1..8]`, `fork_ms`) দিয়ে `choose_prefix()` সবচেয়ে লাভজনক প্রিফিক্স দৈর্ঘ্য (`1..8`) বেছে নেয়। স্যাম্পলিংয়ে ব্রাঞ্চ ইনডেক্সের বদলে টোকেন ডেপথ অনুযায়ী RNG কাউন্টার (`pos0 + depth`) সেট করে যাতে একই ডেপথের সব ব্রাঞ্চ একই র‍্যান্ডম স্ট্রিম পায়।
- **গুরুত্বপূর্ণ হার্ডকোড শর্ত:** `generate.cpp`-এ `sampled_tree` **কেবল তখনই চালু হয় যখন** `temperature == 1.0f && top_p == 0.95f && top_k == 20 && min_p == 0.0f` এবং কোনো পেনাল্টি (`present/repeat/freq`) না থাকে! অন্য যেকোনো টেম্পারেচারে (যেমন `0.6` বা `0.7`) এটি চালু হয় না।

### স্তম্ভ ৫: প্রম্পট রাউট সিডিং (Early Cache Adaptation)
- **ফ্ল্যাগ:** `STRATA_DF2_PROMPT_ROUTES=1` (+ `STRATA_ADAPT_PROMPT_WARM=1`)
- **ফাইল:** `src/prefill/prefill.cpp`, `src/program/generate.cpp`
- **কীভাবে কাজ করে:** ফিউসড GPU প্রিফিল সাধারণত হোস্ট রাউটারে আসে না, ফলে প্রম্পটের বিষয়বস্তু অনুযায়ী কোন এক্সপার্টগুলো গরম তা অ্যাডাপ্টিভ ক্যাশ শুরুতে জানতে পারে না। প্যাচটি `RouteBatch` দিয়ে প্রতি লেয়ারের `m.ids` অ্যাসিঙ্কভাবে পিনড হোস্ট মেমরিতে কপি করে, প্রিফিলের পরেই `usage[e] = 0.125*usage[e] + weight*counts[e]` দিয়ে ইউজেজ টেবিল সিড করে, এবং ডিকোডের প্রথম ৮ রাউন্ডে প্রতি রাউন্ডে ক্যাশ অ্যাডাপ্ট চালায়।

### স্তম্ভ ৬: Direct SSD Engram রিডার অপ্টিমাইজেশন ও ট্রাইগ্রাম-ফার্স্ট RAM হেডস
- **ফ্ল্যাগ:** `--ple-ram-heads auto|N`, `STRATA_PLE_BONUS_EARLY=1`
- **ফাইল:** `include/strata/ngram/ple_reader.hpp`, `src/ngram/ple_reader.cpp`, `include/strata/kernels/ngram.hpp`, `src/kernels/ngram.cpp`, `src/program/generate.cpp`
- **কীভাবে কাজ করে:**
  1. **`PleReader::retire()` (ক্রস-প্ল্যাটফর্ম, কেবল `--ple-io direct`-এ কার্যকর):** স্পেকুলেটিভ প্রিফেচে যেসব টোকেন ভেরিফায়ার বেছে নেয়নি, তাদের আনসাবমিটেড রিড কিউ থেকে ফেলে দেয় এবং ইন-ফ্লাইট রিডগুলোর ডেস্টিনেশন বাফার (`u.dst = nullptr`) মিউটেক্স লকের নিচে ডিট্যাচ করে (ক্যাশ ওয়ার্ম হতে দেয় কিন্তু কলারের বাফার নিরাপদে রিইউজ করা যায়)। এরপর সব মিসিং রো একসাথে ব্যাচ সাবমিট করে ওয়েট করে। `kMaxPrefetch` ৩২ থেকে ৬৪ করা হয়েছে।
  2. **Selected Reads (`generate.cpp`):** অ্যাঙ্কর টোকেনের SSD রিড কমিট হওয়ামাত্র শুরু হয়, কিন্তু বাকি ড্রাফট টোকেনগুলোর ডিরেক্ট SSD রিড ভেরিফায়ার সঠিক ব্রাঞ্চ/উইন্ডো বেছে নেওয়ার পর ইস্যু করা হয় যাতে SATA SSD-তে অপ্রয়োজনীয় রিড না জমে।
  3. **`--ple-ram-heads auto|N` (Windows-only!):** `Q5_1` Engram টেবিলের ১৬টি হেডের মধ্যে ট্রাইগ্রাম হেডগুলো (হেড ৮..১৫) আগে `VirtualAlloc` + `VirtualLock` দিয়ে RAM-এ প্রিলোড করে (`min(ullAvailPhys, ullAvailPageFile)` থেকে `3.5 GiB` বাদ দিয়ে)। Windows-এ এটি `R0 -> R1` (+3.4%) যোগ করে। **Linux-এ `#else` ব্লকে explicit N দিলে রিফিউজ করে এবং `auto` কিছুই করে না।**

### স্তম্ভ ৭: Windows হোস্ট মেমরি র‍্যাঙ্কিং, রোলিং শ্যাডো পুল ও ১ms টাইমার *(সবই Windows-only)*
- **ফ্ল্যাগ:** `STRATA_RESIDENT_SHADOW_MB=1024`, `STRATA_SHADOW_BG_D2H=32`, `STRATA_PROMOTION_SHADOW=1`, `STRATA_RANKED_RAM=1`, `STRATA_SERVE_TIMER=1`
- **ফাইল:** `include/strata/core/exchange_storage.hpp`, `include/strata/core/expert_source.hpp`, `src/core/expert_source.cpp`, `src/core/ranked_host_memory.hpp`, `src/program/generate.cpp`, `cmake/strata_gpu_engine.cmake`
- **কীভাবে কাজ করে:**
  1. **Rolling Shadow Pool (`STRATA_RESIDENT_SHADOW_MB=1024`):** আলাদা `shadow_stream`-এ প্রতি রাউন্ডে সবচেয়ে ঠান্ডা ৩২টি VRAM এক্সপার্টের অ্যাসিঙ্ক D2H কপি ব্যাকগ্রাউন্ডে RAM শ্যাডো পুলে তুলে রাখে। পরে অ্যাডাপ্টিভ সোয়াপে ওই এক্সপার্ট ইভিক্ট হলে সিঙ্ক্রোনাস PCIe D2H রিডব্যাক না করেই **"zero-d2h swap"** হয়ে যায়! (এটি `expert_source.cpp`-এ `#ifdef _WIN32`-এর ভেতর বন্দী।)
  2. **Promotion Shadow (`STRATA_PROMOTION_SHADOW=1`):** রোলিং শ্যাডো না থাকলে ২৫৬ MiB রিং বাফার। (এটিও `#if defined(_WIN32)`।)
  3. **Ranked Host Memory (`STRATA_RANKED_RAM=1`):** Kyoko-এর পিসিতে ৩×৮ GB = ২৪ GB অ্যাসিমেট্রিক ফ্লেক্স-মোড RAM (১৬ GB ডুয়াল-চ্যানেল, ৮ GB সিঙ্গেল-চ্যানেল)। স্টার্টআপে `VirtualAlloc2` + `MapViewOfFile3` দিয়ে ৬৪ MiB সেকশনগুলো রিড-স্পিড বেঞ্চমার্ক করে সবচেয়ে দ্রুত ফিজিক্যাল পেজগুলো এক্সপার্ট অ্যারেনার জন্য বেছে নেয়! (`#if defined(_WIN32) && defined(_M_X64)`)।
  4. **Windows Timer (`STRATA_SERVE_TIMER=1`):** `winmm` লিংক করে `timeBeginPeriod(1)` চালু করে যাতে Windows 11-এর ডিফল্ট ১৫.৬ ms টাইমার জিটার না থাকে।

### স্তম্ভ ৮: বিট-এক্স্যাক্ট CPU/GPU কার্নেল ও ০টি `--use_fast_math`
- **ফাইল:** `src/quant/x86/iq3_s_avx2.inl`, `src/quant/x86/x86_dots.inc`, `src/kernels/cpu/iq_avx2.cpp`, `src/kernels/cpu/iq_avx2_rows.inl`, `src/kernels/cuda/fused_gr.cu`, `src/kernels/cuda/native_mmvq.cu`, `include/strata/kernels/q6k_tc_exact_contract.hpp`, `cmake/backends/cuda.cmake`, `cmake/strata_gpu_engine.cmake`, `include/strata/core/q4_opt.hpp`, `src/kernels/cuda/qsa_decode_attn.cu`, `src/kernels/cuda/qsa_prompt_attn.cu`, `src/kernels/cuda/tree_verify_kernels.cu`, `src/kernels/cuda/verify_kernels.cu`
- **কীভাবে কাজ করে:**
  1. **AVX2 `IQ3_S` আনপ্যাকার (`iq3_s_avx2.inl`):** কম্পাইল-টাইম লুকআপ টেবিল (`tab.high`, `tab.sc`) ও `vpsignb` দিয়ে ক্লিন AVX2 ডট প্রোডাক্ট; ৩২,৭৬৮/৩২,৭৬৮ বিট-এক্স্যাক্ট ম্যাচ। CPU এক্সপার্ট মিসে `IQ3_S` টেনসরে গতি বাড়ায়।
  2. **Paired `Q8_0` CUDA কার্নেল (`sm_86`):** `fused_gr.cu`-এ `gr_down_q8_pair_kernel<T=2|3>` (প্রতি ওয়ার্পে ২ সারি + অ্যালাইনড ৮-বাইট `__ldg` + `__funnelshift_r`) এবং `native_mmvq.cu`-এ `AlignedQ8Pair` (`NCOLS=2|3`, `dev_class()==2`)। মূল FMA/DP4A রিডাকশন অর্ডার অপরিবর্তিত।
  3. **`Q6_K` Tensor Core `ncols >= 8`:** `q6k_tc_exact_contract.hpp` ও `native_mmvq.cu`-এ `Q6_K` এক্স্যাক্ট টেনসর কোর টাইল `9..16` থেকে নামিয়ে `8..16` করা হয়েছে — বিশেষত `ncols == 8, n_in == 2048, n_out == 248320` (৮-টোকেন ভেরিফাই উইন্ডোতে Qwen4-এর `lm_head`) দ্রুত করার জন্য।
  4. **জিরো ফাস্ট-ম্যাথ (`0/68` ইউনিট):** `cuda.cmake` ও `strata_gpu_engine.cmake` থেকে সব `-use_fast_math` / `--use_fast_math` এবং ৪টি `.cu` ফাইল থেকে `#define STRATA_Q81_FASTMATH_DIV` সরিয়ে ফেলা হয়েছে; `q4_opt_lossy()` এক্স্যাক্ট মোডে লসি পাথ বন্ধ রাখে।

---

## ৪. ৩৭ ফাইলের সম্পূর্ণ ফাইল-বাই-ফাইল অডিট টেবিল

নিচের ৩৭টি ফাইলই `patches/custom-strata-vs-v0.2.37.patch`-এর পুরো অংশ। বর্তমান স্টক **Strata `v0.2.44` (`0.1.96`)**-এ এর **কোনোটিই** আপস্ট্রিম মার্জ হয়নি (শুধু আলাদা `linux-gcc-build-fix.patch`-এর ১-লাইন ফিক্সটি `v0.2.44`-এ আছে)।

| # | ফাইল (`engine/`-এর অধীনে) | পরিবর্তন | কী করে | প্ল্যাটফর্ম / GPU সীমা |
|---:|---|---:|---|---|
| 1 | `cmake/backends/cuda.cmake` | ±4 | প্রিফিল টার্গেট থেকে `-use_fast_math` অপসারণ | CUDA (সব GPU) |
| 2 | `cmake/strata_gpu_engine.cmake` | -18 / +3 | ১৪টি নেটিভ `.cu` থেকে `--use_fast_math` অপসারণ; Windows-এ `winmm` লিংক | CUDA / Windows |
| 3 | `include/strata/core/dflash2.hpp` | +21 | `Df2Book`, ইনডেক্সড হেড, `ctx_*` ডায়নামিক ভোক্যাব ও `narrow_tree_` ডিক্লেয়ার | CUDA |
| 4 | `include/strata/core/exchange_storage.hpp` | +75 | রোলিং শ্যাডো বাফার পুল (`add_shadow_buffers`, acquire/detach/attach/return) | Windows-gated caller |
| 5 | `include/strata/core/expert_source.hpp` | +11 | `shadow_*` মেথড ও `ranked_views_` / `shadow_arena_` ফিল্ড | Windows-gated |
| 6 | `include/strata/core/q4_opt.hpp` | ±4 | `q4_opt_lossy()`-এ এক্স্যাক্ট মোডে লসি অপ্ট বাদ | সব GPU |
| 7 | `include/strata/core/runtime_option.hpp` *(নতুন)* | +16 | MSVC `getenv_s` / POSIX `std::getenv` র‍্যাপার | ক্রস-প্ল্যাটফর্ম |
| 8 | `include/strata/core/verify.hpp` | +5 | `direct_cpu_misses()`, `route_slots=80`, `route_stride=64`, `ple_signal=8` | CUDA `sm_86` |
| 9 | `include/strata/core/wide_dispatch.hpp` *(নতুন)* | +38 | `STRATA_WIDE_DISPATCH=1` + `sm_86` চেক ও ১৬-বাইট অ্যালাইনমেন্ট হেল্পার | CUDA `sm_86` only |
| 10 | `include/strata/kernels/dflash2.hpp` | +22 | `Df2Book` স্ট্রাক্ট ও `selector_row()` ইনলাইন লুকআপ | CUDA/HIP |
| 11 | `include/strata/kernels/native_mmvq.hpp` | +5 | `native_mmvq_il_indexed[_supported]` ডিক্লেয়ার | CUDA `sm_86` |
| 12 | `include/strata/kernels/ngram.hpp` | +2 | `PleTable::preload_heads()` ডিক্লেয়ার | Windows-only impl |
| 13 | `include/strata/kernels/q6k_tc_exact_contract.hpp` | ±9 | `Q6_K` এক্স্যাক্ট টেনসর কোর এলিজিবিলিটি `ncols > 8` -> `ncols >= 8` | CUDA `sm_80+` |
| 14 | `include/strata/kernels/tree_verify_kernels.hpp` | ±3 | `df2_select_tree` সিগনেচারে `Df2Book` পাস | CUDA |
| 15 | `include/strata/ngram/ple_reader.hpp` | +11 | `prefix_hits`, `Ticket::ready`, `attach_prefix()`, `retire()` | ক্রস-প্ল্যাটফর্ম (direct IO) |
| 16 | `src/core/dflash2.cpp` | +345 | Mapped host `Df2Book` + hot subset, ইনডেক্সড `Q6_K` হেড, `1024` ডায়নামিক কনটেক্সট রো, CPU `narrow_tree_` স্যাম্পলড ট্রি | CUDA (`sm_86` for indexed head) |
| 17 | `src/core/expert_source.cpp` | +137 | `ranked_host_memory` হুক, `STRATA_RESIDENT_SHADOW_MB` শ্যাডো পুল, `device_hits_only`-তে PCIe স্টেজিং বন্ধ | বেশিরভাগ Windows-only |
| 18 | `src/core/nv_defaults.cpp` | -2 | `sm_86` ডিফল্ট তালিকা থেকে অব্যবহৃত `STRATA_GR_UP75` ও `STRATA_PREFILL_CPU_SHARE_NT` অপসারণ | CUDA `sm_86` |
| 19 | `src/core/ranked_host_memory.hpp` *(নতুন)* | +136 | ৬৪ MiB মেমরি সেকশন বেঞ্চমার্ক করে দ্রুততম ফিজিক্যাল RAM পেজ ম্যাপিং | Windows x64 + CUDA only |
| 20 | `src/core/verify.cpp` | +164 | `direct_cpu_misses`, `dispatch_resident_rows`, `collect_mapped_rows`/`collect_host_plan`, `sh9` T<=24, আলাদা `ple_signal`, ডেপথ-ভিত্তিক স্যাম্পলড ট্রি RNG | CUDA `sm_86` (Qwen4 shape) |
| 21 | `src/kernels/cpu/iq_avx2.cpp` | ±13 | `Fmt32<21>` (`IQ3_S`) ডিকোডারকে `iq3s_avx2::decode`-এ রাউট | x86 AVX2 CPU |
| 22 | `src/kernels/cpu/iq_avx2_rows.inl` | +3 | নন-VNNI AVX2 সিঙ্গেল-রো `IQ3_S`-এ `iq3s_avx2::dot` ব্যবহার | x86 AVX2 (non-VNNI) |
| 23 | `src/kernels/cuda/dflash2.cu` | ±44 | `topk_part_kernel`-এ `idx_map[col] < 0` মাস্কিং; `select`/`select_pair`/`tree16`-এ `Df2Book` | CUDA |
| 24 | `src/kernels/cuda/fused_gr.cu` | +149 | `FASTMATH_DIV` অপসারণ; `sm_86`-এর জন্য `gr_down_q8_pair_kernel<T=2,3>` | CUDA `sm_86` |
| 25 | `src/kernels/cuda/iq_kernels.cu` | +5 | `native_expert_grouped_sh9` ম্যাক্স টোকেন ৮ -> ২৪ (`wide_dispatch` + অ্যালাইনড) | CUDA `sm_86` |
| 26 | `src/kernels/cuda/mapped_expert_rows.cuh` *(নতুন)* | +122 | `plan_and_publish`, `collect_missing`, `copy_nonresident` CUDA কার্নেল | CUDA `sm_86` |
| 27 | `src/kernels/cuda/native_mmvq.cu` | +141 | `AlignedQ8Pair` (`NCOLS=2,3`), `INDEXED` টেমপ্লেট সহ `native_mmvq_il_indexed`, `ncols==8` `Q6_K` TC হুক | CUDA (`sm_86` / Ampere) |
| 28 | `src/kernels/cuda/qsa_decode_attn.cu` | ±2 | `STRATA_ATTN_PF` গেট `q4_opt_enabled()` -> `q4_arch_exact()` | CUDA |
| 29 | `src/kernels/cuda/qsa_prompt_attn.cu` | -1 | `#define STRATA_Q81_FASTMATH_DIV` অপসারণ | CUDA |
| 30 | `src/kernels/cuda/tree_verify_kernels.cu` | ±14 | `FASTMATH_DIV` অপসারণ ও `Df2Book` ইন্টিগ্রেশন | CUDA |
| 31 | `src/kernels/cuda/verify_kernels.cu` | +12 | `FASTMATH_DIV` অপসারণ, `GDN` পাইপলাইন লগিং, `mapped_expert_rows.cuh` ইনক্লুড | CUDA `sm_86` |
| 32 | `src/kernels/ngram.cpp` | +163 | `kMaxPrefetch` 32->64, Windows ট্রাইগ্রাম-ফার্স্ট `preload_heads()`, `gather_batch`-এ `retire()` + ব্যাচ মিস সাবমিট | `retire` সার্বজনীন; `preload_heads` Windows-only |
| 33 | `src/ngram/ple_reader.cpp` | +78 | র‍্যাপঅ্যারাউন্ড `prefix_index()`, `attach_prefix()`, সিঙ্ক হিটে তাৎক্ষণিক `ready` টিকেট, মিউটেক্স-সেফ `retire()` | ক্রস-প্ল্যাটফর্ম (direct IO) |
| 34 | `src/prefill/prefill.cpp` | +41 | ফিউসড প্রিফিলে `RouteBatch` দিয়ে প্রতি লেয়ারের এক্সপার্ট রাউট অ্যাসিঙ্ক D2H কপি | CUDA |
| 35 | `src/program/generate.cpp` | +555 | `PromotionShadow`, `--ple-ram-heads`, `STRATA_SERVE_TIMER`, রোলিং শ্যাডো লুপ, `STRATA_DF2_PROMPT_ROUTES`, `STRATA_DF2_CONFIRM_COPY`, `STRATA_DF2_NARROW_TREE` + `choose_prefix`, `selected_reads` প্রিফেচ | মিশ্র (কপি/ট্রি/রাউট সার্বজনীন; শ্যাডো/টাইমার/RAM-হেড Windows-only) |
| 36 | `src/quant/x86/iq3_s_avx2.inl` *(নতুন)* | +48 | বিট-এক্স্যাক্ট AVX2 `IQ3_S` আনপ্যাকার ও ডট প্রোডাক্ট | x86 AVX2 CPU |
| 37 | `src/quant/x86/x86_dots.inc` | -82 / +4 | `dot_iq3_s_q8_K` AVX2 অংশকে `iq3s_avx2::dot`-এ প্রতিস্থাপন | x86 AVX2 CPU |

---

## ৫. ৫০টি `STRATA_*` এনভায়রনমেন্ট ফ্ল্যাগের অডিট (অনেকগুলোই স্টকে আগে থেকে আছে!)

`configs/rtx3060-12gb-best.json`-এ মোট ৫০টি `STRATA_*` এনভায়রনমেন্ট ভ্যারিয়েবল দেওয়া আছে। সোর্স কোড অডিট করে দেখা গেছে:

- **নতুন (`strata-relic` প্যাচে যোগ করা) — মাত্র ১৩টি:**
  - **Linux + CUDA (`sm_86`)-এ কাজ করে (৭টি):** `STRATA_DF2_CONFIRM_COPY=1`, `STRATA_DF2_CTX_ROWS=1024`, `STRATA_DF2_INDEXED_BOOKS=1`, `STRATA_DF2_INDEXED_HEAD=1`, `STRATA_DF2_NARROW_TREE=1`, `STRATA_DF2_PROMPT_ROUTES=1`, `STRATA_WIDE_DISPATCH=1`।
  - **শুধু Windows-এ কাজ করে (৬টি):** `STRATA_RESIDENT_SHADOW_MB=1024`, `STRATA_SHADOW_BG_D2H=32`, `STRATA_PROMOTION_SHADOW=1`, `STRATA_RANKED_RAM=1`, `STRATA_SERVE_TIMER=1` *(এবং CLI ফ্ল্যাগ `--ple-ram-heads auto`)*।
- **আগে থেকেই স্টক Strata (`v0.2.44`)-এ বিদ্যমান — ৩৭টি!**
  এর মধ্যে বহু গুরুত্বপূর্ণ পারফরম্যান্স সুইচ স্টক `S1` রানে চালু ছিল না (কারণ ১২ GB কার্ডে স্টকে এগুলো অফ বা অপ্ট-ইন থাকে), কিন্তু `R0` রানে সবগুলো চালু ছিল:
  - `STRATA_VERIFY_DEVICE_HITS=1` (অন-ডিভাইস VRAM হিট প্ল্যানিং — ১২ GB কার্ডে ডিফল্টে সবসময় চালু থাকে না)
  - `STRATA_GDN_W64_PIPE=14` (দুই-ওয়ার্প GDN পাইপলাইন)
  - `STRATA_SH_Q8_REUSE=1` (শেয়ার্ড Q8 অ্যাক্টিভেশন রিইউজ)
  - `STRATA_HC_Q8_UP_FAST=1`, `STRATA_MOE_SH9=1`, `STRATA_IQ3_SH9=1`, `STRATA_Q8_TC_EXACT_V2=2`, `STRATA_ROUTE_WIN=1`
  - `STRATA_PIN_BY_NEED=1`, `STRATA_PIN_BY_NEED_SKIP=5600`, `STRATA_ADAPT_PROMPT_WARM=1`, `STRATA_PLE_BONUS_EARLY=1`
  - `STRATA_UBTREE=1`, `STRATA_RTX30_Q4_TREE=1`, `STRATA_EXACT=1`, `STRATA_RTX30_Q4_EXACT=1`, `STRATA_Q4_ARCH_EXACT=1`

> **মূল কথা:** `S1` vs `R0` তুলনায় `R0` শুধু ৩৭ ফাইলের প্যাচই পায়নি, সাথে **৩৭টি অপ্ট-ইন আপস্ট্রিম ফ্ল্যাগের টিউনড প্রোফাইলও** পেয়েছে, যেগুলো `S1` (স্টক)-কে দেওয়া হয়নি।

---

## ৬. সীমাবদ্ধতা, ঝুঁকি ও মেজারমেন্ট সতর্কতা

1. **হার্ডওয়্যার লক-ইন (`sm_86` / RTX 3060 + Qwen4 জ্যামিতি):** `STRATA_WIDE_DISPATCH`, `STRATA_DF2_INDEXED_HEAD`, `gr_down_q8_pair_kernel`, `AlignedQ8Pair` — সবগুলোই `sm_86` (বা Ampere) এবং `N=2048, n_expert=256, k=8` চেক করে। RTX 40/50, AMD, Intel বা Mac-এ প্যাচের বেশিরভাগ অংশ অ্যাক্টিভেটই হবে না।
2. **স্যাম্পলড ট্রি-র কঠোর শর্ত:** `STRATA_DF2_NARROW_TREE=1` কেবল `temp=1.0, top_p=0.95, top_k=20, min_p=0.0` এবং জিরো পেনাল্টিতে কাজ করে।
3. **পুরনো বেস (`v0.2.37` / `0.1.89`):** প্যাচটি `v0.2.37`-এর ওপর বানানো। স্টক `v0.2.44` (`0.1.96`)-এ সরাসরি `git apply` হবে না; নিতে হলে রিবেস করতে হবে, আর `v0.2.37`-এ ফিরে গেলে নতুন মডেল/বাগফিক্স হারাতে হবে।
4. **কোনো ABBA বা পূর্ণ Golden-36 KLD রিপোর্ট নেই:** বেঞ্চমার্কগুলো সিঙ্গেল-পাস রান (`comparison.json`-এ নিজেই স্বীকার করা আছে: *"Treat these as observations from one pass per setting, with no confidence intervals"* এবং স্টকের একই সিডে দু'বারের রানে মাত্র ২/১৬ আউটপুট হ্যাশ মিলেছে)। Linux-এ ১২-টাস্ক Python কোডিং টেস্টে Relic `38/48` বনাম স্টক `v0.2.44` `41/48` (`p = 0.59`, স্ট্যাটিস্টিক্যালি নয়েজের ভেতর)। তবে `--use_fast_math` ০টি থাকায় বড় কোনো কোয়ালিটি লসের লক্ষণ নেই।

---

## ৭. আপনার সেটআপের (Linux + Strata `v0.2.44` / `0.1.96` + 62 GiB RAM + `sm_86`) জন্য বাস্তব করণীয়

আপনার লোকাল বেসলাইন (`baseline_stock_0.1.96.json` ও `bench_real_strata.py`) অনুযায়ী আপনার মেশিনে চলছে **Linux, `sm_86` GPU (12 GB), 8-core/16-thread CPU, এবং 62 GiB RAM** — যেখানে পুরো **20.3 GiB `PLE-Q8_0` টেবিলটি আগেই RAM-এ (`--ple-io ram`)** থাকছে এবং স্টক `0.1.96` দিচ্ছে **`119.98 tok/s` pooled (`111.70` non-copy, `154.45` edit/copy)**।

এর মানে:
- **`strata-relic`-এর যে অংশগুলো আপনার কোনো কাজে আসবে না:** `--ple-ram-heads`, `PleReader::retire()` (আপনি SSD নয়, RAM থেকে PLE পড়ছেন), `STRATA_RANKED_RAM`, `STRATA_RESIDENT_SHADOW_MB`, `STRATA_PROMOTION_SHADOW`, `STRATA_SERVE_TIMER` (সব Windows-only)।
- **প্যাচ ছাড়াই এখনই আপনার স্টক `0.1.96`-এ যা পরীক্ষা করে স্পিড বাড়াতে পারেন:**
  1. **VRAM রিজার্ভ কমানো:** আপনার `bench_real_strata.py`-এ `--vram-reserve-mib 1408` এবং `--kv int8 --kv-resident 65536` দেওয়া আছে (ফলে `6,429` GPU স্লট পাচ্ছেন)। Linux-এ WDDM ঝামেলা না থাকায় `--vram-reserve-mib 512..768` এবং `--kv q4_0` (বা ছোট `--kv-resident 16384..32768`) দিলে অনেক বেশি GPU এক্সপার্ট স্লট ফিট করবে।
  2. **ড্রাফটার ও উইন্ডো:** `qwen4-35b-a3b-dflash2.q4_0.pack` (`--spec 6 --draft-conf 0.35`)-এর বদলে **Dari BF16** (বা Universal DFlash2) + `--spec 8 --draft-conf 0.45` + `--lookup-max-t 64 --lookup-sizes 4,8,12,16,32,64` টেস্ট করুন।
  3. **স্টক `0.1.96`-এর অপ্ট-ইন এনভায়রনমেন্ট ফ্ল্যাগ:** `STRATA_VERIFY_DEVICE_HITS=1`, `STRATA_GDN_W64_PIPE=14`, `STRATA_SH_Q8_REUSE=1`, `STRATA_HC_Q8_UP_FAST=1`, `STRATA_MOE_SH9=1`, `STRATA_IQ3_SH9=1`, `STRATA_Q8_TC_EXACT_V2=2`, `STRATA_ADAPT_PROMPT_WARM=1`।
- **যদি ভবিষ্যতে `strata-relic` থেকে কোড `v0.2.44`/`0.1.96`-এ পোর্ট করতে চান, তবে কেবল এই ৪টি হাই-ভ্যালু মডিউলই পোর্ট করার যোগ্য:**
  1. `STRATA_DF2_INDEXED_BOOKS` + `STRATA_DF2_INDEXED_HEAD` + `STRATA_DF2_CTX_ROWS` (সবচেয়ে বড় VRAM ও নন-কপি জয় — `+350–500 MiB` VRAM সাশ্রয় -> আরও GPU এক্সপার্ট)।
  2. `STRATA_DF2_CONFIRM_COPY` (এডিট/কপি কাজে `154 -> 340+ tok/s`)।
  3. `STRATA_WIDE_DISPATCH` (`mapped_expert_rows.cuh` + `direct_cpu_misses`)।
  4. `STRATA_DF2_PROMPT_ROUTES` + `iq3_s_avx2.inl` + `Q6_K TC ncols>=8` / পেয়ার্ড `Q8_0` কার্নেল।
