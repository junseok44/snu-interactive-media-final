import de.voidplus.leapmotion.*; // 라이브러리 임포트 필수

// =========================================
// Leap Motion Tracker Implementation
// =========================================

class LeapMotionTracker implements IHandTracker {
  LeapMotion leap;
  HandData currentData = new HandData();
  PApplet parent;

  LeapMotionTracker(PApplet p) {
    parent = p;
  }

  void setup() {
    leap = new LeapMotion(parent);
  }

  void update() {
    // 매 프레임 Leap Motion 데이터를 읽어와 currentData 업데이트
    currentData.p1_id = -1;
    currentData.p2_id = -1;

    for (Hand hand : leap.getHands()) {
      int handId = getFingerState(hand);
      
      // 손의 위치(x좌표)로 플레이어 구분
      // Leap Motion 좌표계: 중앙이 0, 왼쪽이 -, 오른쪽이 +
      if (hand.getPosition().x < 0) {
        currentData.p1_id = handId; // 왼쪽 -> Player 1
      } else {
        currentData.p2_id = handId; // 오른쪽 -> Player 2
      }
    }
  }

  HandData getHands() {
    return currentData;
  }

  // Leap Motion Hand 객체를 5비트 정수 ID(0~31)로 변환
  int getFingerState(Hand hand) {
    int state = 0;
    // 엄지(Type 0) ~ 새끼(Type 4)
    // isExtended() 함수를 사용하여 펴짐 여부 확인
    if (hand.getThumb().isExtended()) state |= (1 << 4);
    if (hand.getIndexFinger().isExtended()) state |= (1 << 3);
    if (hand.getMiddleFinger().isExtended()) state |= (1 << 2);
    if (hand.getRingFinger().isExtended()) state |= (1 << 1);
    if (hand.getPinkyFinger().isExtended()) state |= 1;
    
    return state;
  }
}