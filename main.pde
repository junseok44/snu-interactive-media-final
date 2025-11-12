import oscP5.*;
import netP5.*;

// =========================================
// Main (전역 변수 및 setup/draw)
// =========================================

GameManager game;
DataManager data;
IHandTracker tracker; // 핵심: 인터페이스 타입 사용
ArtApplet artApp; // 미디어 아트용 두 번째 창

void setup() {
  size(960, 540); // 게임 화면 (Player View)
  
  // 1. 데이터 매니저 초기화 (가장 먼저)
  data = new DataManager();
  data.loadData(); // 기존 데이터 불러오기

  // 2. 트래커 초기화
  // 현재: MediaPipe + OSC 사용
  tracker = new MediaPipeTracker(this);
  
  // 미래: Leap Motion 도입 시 위 줄을 주석 처리하고 아래 줄 주석 해제
  // tracker = new LeapMotionTracker(this); 
  
  tracker.setup(); // 선택된 트래커의 setup() 호출

  // 3. 게임 매니저 초기화
  game = new GameManager();

  // 4. 미디어 아트 창 실행
  artApp = new ArtApplet();
  PApplet.runSketch(new String[]{"Media Art Display"}, artApp);
}

void draw() {
  background(50); // 어두운 배경

  // 1. 손 데이터 업데이트
  tracker.update();
  HandData currentHands = tracker.getHands();

  // 2. 게임 로직 업데이트
  game.update(currentHands);

  // 3. 게임 화면 그리기
  game.display();
  
  // 디버깅용: 현재 인식된 손 ID 표시
  fill(255);
  textSize(16);
  textAlign(LEFT, TOP);
  text("P1 Hand ID: " + currentHands.p1_id, 10, 10);
  text("P2 Hand ID: " + currentHands.p2_id, 10, 30);
}

// OSC 이벤트 수신 (MediaPipe 사용 시 필수)
void oscEvent(OscMessage msg) {
  // 현재 트래커가 MediaPipeTracker일 때만 이벤트 전달
  if (tracker instanceof MediaPipeTracker) {
    ((MediaPipeTracker)tracker).oscEvent(msg);
  }
}

// 프로그램 종료 시 데이터 저장
void dispose() {
  data.saveData();
  println("Data saved.");
}