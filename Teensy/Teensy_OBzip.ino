/*------------------------------------------------------------------------------
  Teensy-MATLAB Behavioral Task Firmware
  Teensy 4.1
  2025-06-27

  Honggoo Chae,  mnjchae@gmail.com
------------------------------------------------------------------------------*/


/*------------------------------------------------------------------------------
  OVERVIEW 2025.06.27
  ------------------------------------------------------------------------------

  0. System
      Teensy 4.1 controlled from a MATLAB GUI
      ─ receives a 39-byte command packet
      ─ drives Odor / Reward valves, Sniff & Lick ADC
      ─ sends Event (25 B) and Analog (525 B) packets back to MATLAB

  0. Default trial timeline
          |<-- PRE_ODOR_QUIET_MS = 1000 ms -->|<-- odorDurationMs -->|
      t=0 ────────────────────────┬───────────┬───────────────┬─────────
             (ignore all licks)   │  ODOR_ON  │   ODOR_OFF    │  End
                                  │           │               │
                                              |<- lickLatencyMs ->|<- rewardWindowMs ->|

  0. Lick detection
      - 10-sample moving-average of the analog signal (1 kHz → 10 ms window)  
      - ON  if  Vavg ≥ lickStartVoltage (1 V) **and** digital pin is HIGH  
      - OFF if  Vavg < lickEndVoltage (0.4 V) **or** digital pin is LOW

  0. Serial framing
      0xFF × 7  | packetType | … | END_BYTE 0x5A
      CMD 39 B · EVENT 25 B · ANALOG 525 B

------------------------------------------------------------------------------*/

/*------------------------------------------------------------------------------
  QUICK-REFERENCE : Tweaking knobs
  ------------------------------------------------------------------------------

  ┌─ Timing / Flow ─────────────────────────────────────────────────────────────┐
  │  PRE_ODOR_QUIET_MS      1000   // silent baseline before ODOR_ON           │
  │  ODOR_ON_MS             3000   // when odor valve opens after trial start  │
  │  odorDurationMs   → gParams.odorDurationMs   (default 1000 ms) from matlab │
  │  lickLatencyMs    → gParams.lickLatencyMs    (default 100 ms)              │
  │  rewardWindowMs   → gParams.rewardWindowMs   (default 100 ms)              │
  │  gTrialLimitMs          7000   // hard timeout (auto-set in no-odor mode)  │
  └─────────────────────────────────────────────────────────────────────────────┘

  ┌─ Sniff & Lick acquisition ─────────────────────────────────────────────────┐
  │  SNIFF_CHUNK_SIZE        250   // 250 samples ≈ 50 ms @5 kHz               │
  │  LICK_CHUNK_SIZE          50   // 50 samples/port per chunk                │
  │  LICK_MA_SAMPLES          10   // 10-point MA (==10 ms @1 kHz)             │
  │  lickStartVoltage       1.0 V  // lick ON threshold after MA              │
  │  lickEndVoltage         0.4 V  // lick OFF threshold                      │
  └─────────────────────────────────────────────────────────────────────────────┘

  ┌─ Hardware map ─────────────────────────────────────────────────────────────┐
  │  NUM_ODORS                4    // update odorPins[] if you add valves      │
  │  odorPins[]        {2,3,4,5,6,7}                                           │
  │  rewardAValvePin         31                                                │
  │  rewardBValvePin         32                                                │
  │  lickADigitalPin         24      lickBDigitalPin         25               │
  │  lickAAnalogPin          14      lickBAnalogPin          15               │
  │  sniffAnalogPin          16                                                │
  │  PULSE_OUTPUT_PIN        10      SINE_OUTPUT_PIN          9               │
  └─────────────────────────────────────────────────────────────────────────────┘

  ┌─ Packet sizes & checksum ──────────────────────────────────────────────────┐
  │  PREAMBLE_LENGTH           7   // 0xFF × 7                                │
  │  CMD_PACKET_LEN           39   // MATLAB ➜ Teensy                         │
  │  EVENT_PACKET_SIZE        25   // Teensy ➜ MATLAB (events)                │
  │  ANALOG_PACKET_SIZE      525   // Teensy ➜ MATLAB (sniff/lick chunk)      │
  └─────────────────────────────────────────────────────────────────────────────┘

  HOW TO CHANGE COMMON SETTINGS
  ---------------------------------------------------------------------------
  •  Odor ON timing          →  ODOR_ON_MS
  •  Baseline quiet period   →  PRE_ODOR_QUIET_MS
  •  Trial timeout           →  gTrialLimitMs (override after parseCommandPacket)

  NOTES
  ---------------------------------------------------------------------------
  1)  Analog + Digital lick detection greatly reduces false touches;  
      thresholds are lickStartVoltage / lickEndVoltage.

  2)  Extending NUM_ODORS  
        – enlarge odorPins[] and adjust GPIO wiring  
        – match the new count in MATLAB’s StimulationManager.

------------------------------------------------------------------------------*/

#include <Arduino.h>
#include <ADC.h>           
#include <IntervalTimer.h> // Hardware timers for sniff/lick sampling

/* -------------------------------------------------------------------------- */
/*                               PIN DEFINITIONS                              */
/* -------------------------------------------------------------------------- */
// Odor valves (10)
static const int odorPins[6]     = {2,3,4,5,6,7};
static const uint8_t NUM_ODORS = 4;
// Reward valves
static const int rewardAValvePin  = 31;
static const int rewardBValvePin  = 32;
// Lick: digital + analog (capacitive touch verification)
static const int lickADigitalPin  = 24;
static const int lickAAnalogPin   = 14; // A0
static const int lickBDigitalPin  = 25;
static const int lickBAnalogPin   = 15; // A1
// Sniff pressure transducer
static const int sniffAnalogPin   = 16; // A2
// Extra pins used by original “code B”
static const int SINE_OUTPUT_PIN  = 9;   // 
static const int PULSE_OUTPUT_PIN = 10;  // digital pulse 

/* -------------------------------------------------------------------------- */
/*                          SERIAL PROTOCOL CONSTANTS                         */
/* -------------------------------------------------------------------------- */
#define PREAMBLE_LENGTH 7
static const uint8_t PREAMBLE[PREAMBLE_LENGTH] = {0xFF,0xFF,0xFF,0xFF,0xFF,0xFF,0xFF};
static const uint8_t END_BYTE = 0x5A;

#define CMD_PACKET_LEN      39    // 39‑byte command (MATLAB → Teensy)
#define EVENT_PACKET_SIZE   25    // 7 preamble + 18
#define ANALOG_PACKET_SIZE  525   // 7 + 512 + 3






/* -------------------------------------------------------------------------- */
/*                             TRIAL PARAM STRUCT                             */
/* -------------------------------------------------------------------------- */
struct TrialParams {
  bool    isEarlyTraining;
  bool    detectionWithoutLatency;
  bool    rewardOptionWithoutOdor;
  uint8_t rewardMethod;           // 0=Always,1=Cond.NoLat,2=Cond.Std
  uint8_t rewardDurationMs;
  uint16_t odorDurationMs;
  uint8_t lickLatencyMs;
  uint8_t rewardWindowMs;
  uint8_t currentOdor;            // 1‑10
  bool    lickModeDual;
  bool    sniffEnable;
  uint8_t sniffRateKHz;           // (kHz)
  bool    lickEnable;
  uint8_t lickRateKHz;            // (kHz)
  uint8_t rewardPort;             // 0:A, 1:B
  uint8_t noOdorOrWithOdorTime;
  uint8_t noOdorOrWithOdorTrials;
  bool    manualRewardA;
  bool    manualRewardB;
  bool    isGoOdorA;
  bool    isGoOdorB;
};
static TrialParams gParams;

/* -------------------------------------------------------------------------- */
/*                         TRIAL / TASK STATE VARIABLES                       */
/* -------------------------------------------------------------------------- */
static bool trialRunning     = false;
static elapsedMillis trialClock;          // ms since trial start
static bool odorOn           = false;
static bool odorOff          = false;
static uint32_t odorOnTime   = 0;
static uint32_t odorOffTime  = 0;
static bool rewardOnceGiven  = false;
static bool earlyLickInvalid = false;   

// non‑blocking valve timers
static bool RewardvalveAOn   = false;
static bool RewardvalveBOn   = false;
static uint32_t RewardvalveAOnStart = 0;
static uint32_t RewardvalveBOnStart = 0;

/* -------------------------------------------------------------------------- */
/*                       SNIFF / LICK DATA ACQUISITION                        */
/* -------------------------------------------------------------------------- */
IntervalTimer sniffTimer;
IntervalTimer lickTimer;

static const uint16_t SNIFF_CHUNK_SIZE = 250;
static volatile uint16_t sniffBuf[SNIFF_CHUNK_SIZE];
static volatile uint16_t sniffIndex = 0;
static volatile uint32_t sniffTimestamp = 0;

static const uint16_t LICK_CHUNK_SIZE = 50;
static volatile uint16_t lickA_buf[LICK_CHUNK_SIZE];
static volatile uint16_t lickB_buf[LICK_CHUNK_SIZE];
static volatile uint16_t lickIndex = 0;

static elapsedMillis chunkClock;

static const int   LICK_MA_SAMPLES  = 10;   // moving‑average length (10ms)
static float lickA_MAvg = 0;
static float lickB_MAvg = 0;

static bool  lickA_touchActive = false;
static uint32_t lickA_touchStart = 0;
static bool  lickB_touchActive = false;
static uint32_t lickB_touchStart = 0;

static bool lickA_detected = false;
static bool lickB_detected = false;

static const float lickStartVoltage = 1;  // lick 시작 기준 (V)
static const float lickEndVoltage   = 0.4;  // lick 종료 기준 (V)

/* -------------------------------------------------------------------------- */
/*                   WAVEFORM GENERATOR                 */
/* -------------------------------------------------------------------------- */
float sineFrequency   = 1.0;  // Hz
float noiseLevel      = 0.0;  // 0‑1
float pulseFrequency  = 1.0;  // Hz
float pulseDutyCycle  = 50.0; // %
bool  usePulseWave    = true; // true=pulse, false=sine

/* -------------------------------------------------------------------------- */
/*                     TOUCH DETECTION           */
/* -------------------------------------------------------------------------- */
const int ANALOG_TOUCH_PIN  = lickAAnalogPin; // reuse A0
const int DIGITAL_INPUT_PIN = lickADigitalPin; // reuse D24
const float TOUCH_THRESHOLD = 1.65;
const int denoiseSamples    = 10;
float analogHistory[denoiseSamples];
int   analogIdx = 0;

/*     */
const uint32_t PRE_ODOR_QUIET_MS  = 1000;          
const uint32_t ODOR_ON_MS   = 3000;         

inline bool inBaselineIgnore()
{   // odorOn − quiet 이전 : 완전 무시
    return trialClock < ODOR_ON_MS - PRE_ODOR_QUIET_MS;
}


/* */
static uint32_t gTrialLimitMs = 7000;

/* -------------------------------------------------------------------------- */
/*                         FORWARD FUNCTION DECLARATIONS                      */
/* -------------------------------------------------------------------------- */
void parseCommandPacket();                 // Serial Rx 39B
void startTrial();
void stopTrial();
void handleTrial();
void handleOdor();
void handleRewardLogic();
bool checkLickDetected();
void sniffCallback();
void lickCallback();
void handleTouchLick(int channel, const char* label);
bool computeIsCorrect();
void generatePulse(float freq = 1.0, float duty = 0.5);   // ★ 이 줄 추가!

inline void sendEvent(uint8_t op);         // thin wrapper
inline void sendTrialCorrect(bool flag);
inline void sendTrialFinal();
void sendAnalogPacket(uint8_t packetType, uint16_t* buf, int n, uint32_t t0, uint16_t nValid);

/* -------------------------------------------------------------------------- */
/*                        GENERIC SERIAL SEND HELPERS                         */
/* -------------------------------------------------------------------------- */
void sendEventPacket(uint8_t opcode, uint32_t t1, uint32_t t2)
{
  uint8_t pkt[EVENT_PACKET_SIZE] = {0};
  memcpy(pkt, PREAMBLE, PREAMBLE_LENGTH);
  pkt[7]  = 0;          // packetType = 0 (event)
  pkt[8]  = opcode;
  memcpy(&pkt[9],  &t1, 4);
  memcpy(&pkt[13], &t2, 4);
  // 17‑23 reserved = 0
  uint16_t sum = 0;
  for (int i = 7; i <= 21; ++i) sum += pkt[i];
  pkt[22] = sum & 0xFF;
  pkt[23] = END_BYTE;
  pkt[24] = 0x00;                 // 마지막 바이트 dummy

  Serial.write(pkt, EVENT_PACKET_SIZE);
}

void sendAnalogPacket(uint8_t packetType, uint16_t* buf, int n, uint32_t t0, uint16_t nValid)
{
  uint8_t pkt[ANALOG_PACKET_SIZE] = {0};
  memcpy(pkt, PREAMBLE, PREAMBLE_LENGTH);
  pkt[7] = packetType;  // packetType = 1 (analog)
  for (int i = 0; i < n; ++i){
    pkt[8 + i*2]     =  buf[i]       & 0xFF;
    pkt[8 + i*2 + 1] = (buf[i] >> 8) & 0xFF;
  }
  memcpy(&pkt[508], &t0, 4);
  memcpy(&pkt[512], &nValid, 2); 
  // 514~521:  reserved
  uint16_t sum = 0;
  for (int i = 7; i <= 521; ++i) sum += pkt[i];
  pkt[522] = sum & 0xFF;
  pkt[523] = END_BYTE;            // 0x5A
  pkt[524] = 0x00;    
  Serial.write(pkt, ANALOG_PACKET_SIZE);
}

/* -- Thin wrappers -- */
inline void sendEvent(uint8_t op)                 
{ sendEventPacket(op, millis(), 0); 
}
inline void sendTrialCorrect(bool flag)           { sendEventPacket(10, millis(), flag ? 1 : 0); }
inline void sendTrialFinal()                      { sendEventPacket(11, millis(), 0); }

/* -------------------------------------------------------------------------- */
/*                                   SETUP                                    */
/* -------------------------------------------------------------------------- */
void setup()
{
 
  Serial.begin(2000000);

  // Output pins
  for (int i=0;i<NUM_ODORS;i++){ pinMode(odorPins[i], OUTPUT); digitalWrite(odorPins[i], LOW); }
  pinMode(rewardAValvePin, OUTPUT); digitalWrite(rewardAValvePin, LOW);
  pinMode(rewardBValvePin, OUTPUT); digitalWrite(rewardBValvePin, LOW);
  pinMode(SINE_OUTPUT_PIN,  OUTPUT);
  pinMode(PULSE_OUTPUT_PIN, OUTPUT);
  pinMode(11, OUTPUT); digitalWrite(11, LOW);
  pinMode(12, OUTPUT); digitalWrite(12, LOW);

  // Input pins
  pinMode(lickADigitalPin, INPUT_PULLDOWN);
  pinMode(lickBDigitalPin, INPUT_PULLDOWN);
  pinMode(ANALOG_TOUCH_PIN, INPUT);
  pinMode(DIGITAL_INPUT_PIN, INPUT_PULLDOWN);

  // Dummy timers (disabled)
  sniffTimer.begin(nullptr, 1000000);
  lickTimer.begin(nullptr, 1000000);
  sniffTimer.end();
  lickTimer.end();
}

/* -------------------------------------------------------------------------- */
/*                                    LOOP                                    */
/* -------------------------------------------------------------------------- */
void loop()
{
  /* 1) Command packet (39 bytes) 처리 */
  parseCommandPacket();

  /* 2) Manual reward (independent of trial) */
  if (gParams.manualRewardA) {
    digitalWrite(rewardAValvePin, HIGH);
    delay(gParams.rewardDurationMs);
    digitalWrite(rewardAValvePin, LOW);
    gParams.manualRewardA = false;
    sendTrialFinal();
    return;
  }
  if (gParams.manualRewardB) {
    digitalWrite(rewardBValvePin, HIGH);
    delay(gParams.rewardDurationMs);
    digitalWrite(rewardBValvePin, LOW);
    gParams.manualRewardB = false;
    sendTrialFinal();
    return;
  }

  /* 3) Trial execution */
  if (trialRunning) {
    handleTrial();
    handleTouchLick(0, "LickA");
    handleTouchLick(1, "LickB");
  }

  /* 4) Periodic sniff/lick chunk send (every ≈50 ms) */
  if (chunkClock > 50) {
    chunkClock = 0;
    noInterrupts();
    uint16_t sIndex = sniffIndex; sniffIndex = 0;
    uint16_t lIndex = lickIndex;  lickIndex  = 0;
    uint32_t ts     = sniffTimestamp;
    interrupts();

    if (gParams.sniffEnable && sIndex >= SNIFF_CHUNK_SIZE)
      sendAnalogPacket(1, (uint16_t*)sniffBuf, SNIFF_CHUNK_SIZE, ts, sIndex);
    if (gParams.lickEnable  && lIndex >= LICK_CHUNK_SIZE) {
      sendAnalogPacket(2, (uint16_t*)lickA_buf, LICK_CHUNK_SIZE, millis(), lIndex);
      sendAnalogPacket(3, (uint16_t*)lickB_buf, LICK_CHUNK_SIZE, millis(),lIndex);
    }
  }

  /* 5) Non‑blocking reward valve auto‑close */
  if (RewardvalveAOn && (millis() - RewardvalveAOnStart >= gParams.rewardDurationMs)) {
    digitalWrite(rewardAValvePin, LOW); RewardvalveAOn = false;
  }
  if (RewardvalveBOn && (millis() - RewardvalveBOnStart >= gParams.rewardDurationMs)) {
    digitalWrite(rewardBValvePin, LOW); RewardvalveBOn = false;
  }

  delayMicroseconds(10); // main loop breath
}

/* -------------------------------------------------------------------------- */
/*                         SERIAL RX : 39‑BYTE COMMAND                        */
/* -------------------------------------------------------------------------- */
void parseCommandPacket()
{
    if (Serial.available() < CMD_PACKET_LEN) return;

    uint8_t raw[CMD_PACKET_LEN];
    Serial.readBytes((char*)raw, CMD_PACKET_LEN);

    /* ── 헤더 / 체크섬 확인 ───────────────────────── */
    if (raw[0] != 0xAA || raw[38] != 0x55) return;
    uint8_t sum = 0;
    for (int i = 1; i <= 36; ++i) sum += raw[i];
    if (sum != raw[37]) return;             // checksum fail

    /* ── 18 × uint16 little‑endian으로 언패킹 ─────── */
    uint16_t p[18];
    for (int i = 0; i < 18; ++i) {
        p[i] = (uint16_t)raw[1+i*2] | ((uint16_t)raw[1+i*2+1] << 8);
    }
    /* p[0] = byte1, p[1] = rewardDuration, … 동일한 순서 */

    /* ---------- gParams 매핑 ---------- */
    uint16_t b0 = p[0];                    // byte1
    gParams.isEarlyTraining         =  b0 & 0x0001;
    gParams.detectionWithoutLatency =  b0 & 0x0002;
    gParams.rewardOptionWithoutOdor =  b0 & 0x0008;
    gParams.rewardMethod            = (b0 >> 4) & 0x0003;

    gParams.rewardDurationMs        =  p[1];
    gParams.odorDurationMs          =  p[2];
    gParams.lickLatencyMs           =  p[3];
    gParams.rewardWindowMs          =  p[4];
    gParams.currentOdor             =  p[5];
    gParams.lickModeDual            =  p[6];
    gParams.sniffEnable             =  p[7];
    gParams.sniffRateKHz            =  p[8];
    gParams.lickEnable              =  p[9];
    gParams.lickRateKHz             =  p[10];
    gParams.rewardPort              =  p[11];
    gParams.noOdorOrWithOdorTime    =  p[12];
    gParams.noOdorOrWithOdorTrials  =  p[13];
    gParams.manualRewardA           =  p[14];
    gParams.manualRewardB           =  p[15];
    gParams.isGoOdorA               =  p[16];
    gParams.isGoOdorB               =  p[17];

    if (gParams.rewardOptionWithoutOdor) {
      gTrialLimitMs = (uint32_t)p[12] * 1000UL-500;
      if (gTrialLimitMs == 0) gTrialLimitMs = 5000;
    } else {
      gTrialLimitMs = 7000;
    }

    /* manualRewardA/B가 BOTH 0일 때만 trial 시작 */
    if (!gParams.manualRewardA && !gParams.manualRewardB)
        startTrial();
}



/* -------------------------------------------------------------------------- */
/*                               TRIAL CONTROL                                */
/* -------------------------------------------------------------------------- */
void startTrial()
{
  if (trialRunning) return;

  trialRunning    = true;
  trialClock      = 0;
  odorOn          = false;
  odorOff         = false;
  rewardOnceGiven = false;
  earlyLickInvalid = false;
  lickA_detected  = false;
  lickB_detected  = false;

  resetSinglePulse();
  resetMultiPulses();

  /* enable timers */
  if (gParams.sniffEnable && gParams.sniffRateKHz > 0) {
    uint32_t us = 1000UL / gParams.sniffRateKHz;
    sniffIndex = 0;
    sniffTimer.begin(sniffCallback, us);
  } else sniffTimer.end();

  if (gParams.lickEnable && gParams.lickRateKHz > 0) {
    uint32_t us = 1000UL / gParams.lickRateKHz;
    lickIndex = 0;
    lickTimer.begin(lickCallback, us);
  } else lickTimer.end();


  sendEvent(1); // TRIAL_START
}

void stopTrial()
{
  if (!trialRunning) return;

  if (!gParams.rewardOptionWithoutOdor && odorOn && !odorOff) {
    if (gParams.currentOdor>=1 && gParams.currentOdor<=10)
      digitalWrite(odorPins[gParams.currentOdor-1], LOW);
    sendEvent(3); // ODOR_OFF
  }
  sniffTimer.end();
  lickTimer.end();

  sendTrialCorrect(computeIsCorrect());
  sendTrialFinal();
  trialRunning = false;
}

void handleTrial()
{
  //generateSinglePulse(11, 6000, 80, trialClock);
  generateMultiplePulses(12, trialClock);

  generatePulse(1.0, 0.1);
  handleOdor();
  handleRewardLogic();

  uint32_t limitMs = gTrialLimitMs;
  if (trialClock > limitMs) stopTrial();
}

void handleOdor() {
  if (!gParams.rewardOptionWithoutOdor) {
    if (!odorOn && trialClock >= ODOR_ON_MS) {
      if (gParams.currentOdor>=1&&gParams.currentOdor<=NUM_ODORS)
        digitalWrite(odorPins[gParams.currentOdor-1], HIGH);
      odorOn = true; odorOnTime = millis();
      sendEvent(2); // ODOR_ON
    }
    else if (!odorOff) {
      if (trialClock >= (ODOR_ON_MS + gParams.odorDurationMs)) {
        if (gParams.currentOdor>=1&&gParams.currentOdor<=NUM_ODORS)
          digitalWrite(odorPins[gParams.currentOdor-1], LOW);
        odorOff = true; odorOffTime = millis();
        sendEvent(3); // ODOR_OFF
      }
    }
  }
}

void handleRewardLogic()
{
    const uint32_t now = millis();



    // Baseline Ignore 구간 처리
    if (inBaselineIgnore()) {
        if (checkLickDetected()) {
            // 이벤트 기록(Opcodes는 handleTouchLick에서 이미 보냄)
            // 그러나 이 구간 lick은 earlyLickInvalid에 영향을 주지 않음
            lickA_detected = false;  // 기록만 하고 다음 lick을 위해 즉시 리셋
            lickB_detected = false;
        }
        return;
    }

    auto isGoTrial = [&]() -> bool {
        return (!gParams.lickModeDual) ? gParams.isGoOdorA
                                       : (gParams.isGoOdorA || gParams.isGoOdorB);
    };

    auto giveReward = [&](uint8_t port) {
        if (gParams.rewardMethod != 1 && earlyLickInvalid) return;

        if (port == 0) {
            digitalWrite(rewardAValvePin, HIGH);
            RewardvalveAOn = true;
            RewardvalveAOnStart = now;
            sendEvent(8); // REWARD_A_ON
        } else {
            digitalWrite(rewardBValvePin, HIGH);
            RewardvalveBOn = true;
            RewardvalveBOnStart = now;
            sendEvent(9); // REWARD_B_ON
        }
        rewardOnceGiven = true;
    };

    if (gParams.rewardMethod == 0) {  // Always Reward
        if (odorOn && !rewardOnceGiven && (now - odorOnTime >= 1000) && isGoTrial())
            giveReward(gParams.rewardPort);
        return;
    }

    if (gParams.rewardOptionWithoutOdor) {
      if (!rewardOnceGiven && now >=gParams.lickLatencyMs) {
        giveReward(gParams.rewardPort);
      }
      return;
    }




    uint32_t windowStart, windowEnd;

    if (gParams.rewardMethod == 1) {  // Conditional No Latency
        windowStart = odorOnTime + gParams.lickLatencyMs;
        windowEnd = windowStart + gParams.odorDurationMs + gParams.rewardWindowMs;

        if (!earlyLickInvalid && isGoTrial() && now < windowStart && checkLickDetected()) {
            earlyLickInvalid = true;
            lickA_detected = false;
            lickB_detected = false;
            return;
        }
        if (!rewardOnceGiven && !earlyLickInvalid && isGoTrial() && now >= windowStart && now < windowEnd && checkLickDetected()) {
            giveReward(gParams.rewardPort);
            return;
        }
        if (!earlyLickInvalid && !rewardOnceGiven && isGoTrial() && now >= windowEnd && checkLickDetected()) {
            earlyLickInvalid = true;
            return;
        }
    } else { // Conditional Standard (with latency)
        if (!odorOff) {
            if (!earlyLickInvalid && isGoTrial() && checkLickDetected()) {
                earlyLickInvalid = true;
                lickA_detected = false;
                lickB_detected = false;
            }
            return;
        }
        windowStart = odorOffTime + gParams.lickLatencyMs;
        windowEnd = windowStart + gParams.rewardWindowMs;

        if (!earlyLickInvalid && isGoTrial() && now < windowStart && checkLickDetected()) {
            earlyLickInvalid = true;
            lickA_detected = false;
            lickB_detected = false;
            return;
        }
        if (!rewardOnceGiven && isGoTrial() && now >= windowStart && now < windowEnd && checkLickDetected()) {
            giveReward(gParams.rewardPort);
            return;
        }
        if (!earlyLickInvalid && !rewardOnceGiven && isGoTrial() && now >= windowEnd && checkLickDetected()) {
            earlyLickInvalid = true;
            return;
        }
    }
}


/* --------------------------------------------------------------------------
 *                       LICK DETECTION 
 * -------------------------------------------------------------------------- */
bool checkLickDetected() {
    if (!gParams.lickModeDual) {
        return lickA_detected;
    } else {
        return lickA_detected || lickB_detected;
    }
}


/* -------------------------------------------------------------------------- */
/*                            SNIFF / LICK CALLBACKS                          */
/* -------------------------------------------------------------------------- */
void sniffCallback()
{
  if (sniffIndex < SNIFF_CHUNK_SIZE) {
    if (sniffIndex == 0) sniffTimestamp = millis();
    sniffBuf[sniffIndex++] = (uint16_t)analogRead(sniffAnalogPin);
  }
}

/* ---------- 전역/정적 변수 ---------- */
#define MA_LEN 10
static float bufA[MA_LEN] = {0};
static float bufB[MA_LEN] = {0};
static int   idx     = 0;
static int   filled  = 0;
static float sumA    = 0;
static float sumB    = 0;

/* ---------- lickCallback() 내부 ---------- */
void lickCallback()
{
    if (lickIndex < LICK_CHUNK_SIZE) {
        uint16_t aVal = (uint16_t)analogRead(lickAAnalogPin);
        uint16_t bVal = (uint16_t)analogRead(lickBAnalogPin);
        lickA_buf[lickIndex] = aVal;
        lickB_buf[lickIndex] = bVal;
        lickIndex++;

        /* ADC → 전압 */
        float vA = aVal * (3.3f / 1023.0f);
        float vB = bVal * (3.3f / 1023.0f);

        /* ----- 이동평균 (링버퍼) ----- */
        sumA -= bufA[idx];   // 가장 오래된 값 제거
        bufA[idx] = vA;      // 새 값 삽입
        sumA += vA;          // 합 갱신

        sumB -= bufB[idx];
        bufB[idx] = vB;
        sumB += vB;

        idx = (idx + 1) % MA_LEN;
        if (filled < MA_LEN) filled++;

        lickA_MAvg = sumA / filled;
        lickB_MAvg = sumB / filled;
    }
}



/* -------------------------------------------------------------------------- */
/*                          LICK EVENT SENDER                         */
/* -------------------------------------------------------------------------- */
void handleTouchLick(int ch, const char* label)
{
  uint32_t now = millis();
  int digSig = (ch==0) ? digitalRead(lickADigitalPin) : digitalRead(lickBDigitalPin);
  float avgV = (ch==0) ? lickA_MAvg : lickB_MAvg;

  if (digSig==HIGH && avgV >= lickStartVoltage) {
    if (ch==0 && !lickA_touchActive) {
      lickA_touchActive = true;
      lickA_touchStart = now;
      sendEvent(4);  // LickA ON event 전송
      lickA_detected = true;
    }
    if (ch==1 && !lickB_touchActive) {
      lickB_touchActive = true;
      lickB_touchStart = now;
      sendEvent(6);  // LickB ON event 전송
      lickB_detected = true;
    }
  }
  if (digSig==LOW  || avgV < lickEndVoltage) {
    if (ch==0 && lickA_touchActive) {
      lickA_touchActive=false;
      sendEvent(5); // LickA OFF event 전송
    }
    if (ch==1 && lickB_touchActive) {
      lickB_touchActive=false;
      sendEvent(7); // LickB OFF event 전송
    }
  }
}

/* -------------------------------------------------------------------------- */
/*                          TRIAL OUTCOME EVALUATION                          */
/* -------------------------------------------------------------------------- */
bool computeIsCorrect()
{
    if (earlyLickInvalid) return false;

    if (!gParams.lickModeDual) {
        return gParams.isGoOdorA ? lickA_detected : !lickA_detected;
    } else {
        if (gParams.isGoOdorA && !gParams.isGoOdorB) return lickA_detected;
        if (!gParams.isGoOdorA && gParams.isGoOdorB) return lickB_detected;
        return (!lickA_detected && !lickB_detected);
    }
}

/* -------------------------------------------------------------------------- */
/*                   EXTRA FUNCTIONS (Waveform Generator, etc.)               */
/* -------------------------------------------------------------------------- */
void generateSineWave()
{
  static unsigned long lastT = 0;
  unsigned long now = micros();
  if (now - lastT >= 1000) { // ~1 kHz
    lastT = now;
    float tSec = now/1.0e6;
    float v = 1.65 + 1.65 * sinf(2*PI*sineFrequency*tSec);
    v += ((random(-100,100)/100.0)*noiseLevel);
    analogWrite(SINE_OUTPUT_PIN, (v/3.3)*4095);
  }
}

void generatePulse(float freq, float duty)
{
    static unsigned long lastMicros = 0;
    static bool pulseState = false;
    unsigned long period_us = 1000000UL / freq;
    unsigned long highTime_us = period_us * duty;
    unsigned long now_us = micros();
    unsigned long elapsed = now_us - lastMicros;

    if (!pulseState && elapsed >= 0) {
        // LOW 상태에서 HIGH로 바꿀 때
        if (elapsed >= period_us - highTime_us) {
            pulseState = true;
            digitalWrite(PULSE_OUTPUT_PIN, HIGH);
            lastMicros = now_us;
        }
    } else if (pulseState) {
        // HIGH 상태에서 LOW로 바꿀 때
        if (elapsed >= highTime_us) {
            pulseState = false;
            digitalWrite(PULSE_OUTPUT_PIN, LOW);
            lastMicros = now_us;
        }
    }
}


// 
static bool singlePulseSent = false;
static uint32_t singlePulseStart = 0;

void resetSinglePulse() {
  singlePulseSent = false;
  singlePulseStart = 0;
}

void generateSinglePulse(int PIN, uint32_t targetTimeMs, uint32_t durationMs, uint32_t trialTimeMs)
{
    if (!singlePulseSent && trialTimeMs >= targetTimeMs) {
        digitalWrite(PIN, HIGH);
        singlePulseStart = millis();
        singlePulseSent = true;
    }
    if (singlePulseSent && (millis() - singlePulseStart >= durationMs)) {
        digitalWrite(PIN, LOW);
        // 여러 번 pulse 필요하면 singlePulseSent = false; 로 재활성화
    }
} 

// 펄스 타임/지속시간 설정
const int NUM_PULSES = 2;
const uint32_t pulseTimes[NUM_PULSES] = {1050, 2290};  // ms (원하는 타임)
const uint32_t pulseDurations[NUM_PULSES] = {80, 100};  // ms

// 각 펄스의 상태
//static bool pulseSent[NUM_PULSES] = {false, false};
static uint32_t pulseStart[NUM_PULSES] = {0, 0};

/* 0 = Not yet, 1 = HIGH 상태(진행중), 2 = Done */
static uint8_t pulseState[NUM_PULSES] = {0};

void generateMultiplePulses(int PIN, uint32_t trialTimeMs)
{
    for (int i = 0; i < NUM_PULSES; ++i)
    {
        switch (pulseState[i])
        {
            case 0:   // 아직 시작 안 함
                if (trialTimeMs >= pulseTimes[i]) {
                    digitalWrite(PIN, HIGH);
                    pulseStart[i]  = millis();
                    pulseState[i]  = 1;          // 진행중
                }
                break;

            case 1:   // HIGH 진행중
                if (millis() - pulseStart[i] >= pulseDurations[i]) {
                    digitalWrite(PIN, LOW);
                    pulseState[i] = 2;           // 끝남
                }
                break;

            case 2:   // 이미 끝난 펄스 → 아무것도 안 함
            default:
                break;
        }
    }
}

void resetMultiPulses()
{
    for (int i = 0; i < NUM_PULSES; ++i) {
        pulseState[i] = 0;
        pulseStart[i] = 0;
    }
    digitalWrite(12, LOW);   // 핀 초기 상태
}

