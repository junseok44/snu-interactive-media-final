// =========================================
// Hand Tracker Implementations
// =========================================

class MediaPipeTracker implements IHandTracker {
  OscP5 osc;
  HandData currentData = new HandData();
  PApplet parent;

  MediaPipeTracker(PApplet p) { parent = p; }

  void setup() {
    // 12000 포트에서 OSC 메시지를 기다립니다.
    osc = new OscP5(parent, 12000); 
  }

  void update() { 
    // OSC는 이벤트 기반으로 작동하므로 매 프레임 호출할 업데이트 로직이 없습니다.
  }

  HandData getHands() { return currentData; }

  // 실제 OSC 메시지 처리 (메인 스케치의 oscEvent에서 호출됨)
  void oscEvent(OscMessage msg) {
    if (msg.checkAddrPattern("/hands")) {
      currentData.p1_id = msg.get(0).intValue();
      currentData.p2_id = msg.get(1).intValue();
    }
  }
}