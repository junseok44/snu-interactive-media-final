import oscP5.*;
import netP5.*;

// =========================================
// Main (전역 변수 및 setup/draw)
// =========================================

GameManager game;
DataManager data;
IHandTracker tracker; // 핵심: 인터페이스 타입 사용
ArtApplet artApp; // 미디어 아트용 두 번째 창
PFont koreanFont; // 한글 폰트

void setup() {
  size(1280, 720); // 게임 화면 (Player View)
  
  // 한글 폰트 로드 (macOS 시스템 폰트 사용)
  // 사용 가능한 폰트 목록 확인
  String[] availableFonts = PFont.list();
  String[] preferredFonts = {"AppleGothic", "NanumGothic", "NanumBarunGothic", "Malgun Gothic", "Apple SD Gothic Neo"};
  koreanFont = null;
  
  // 선호하는 폰트 중 사용 가능한 것 찾기
  for (String preferred : preferredFonts) {
    for (String available : availableFonts) {
      if (available.equals(preferred)) {
        koreanFont = createFont(preferred, 32);
        println("한글 폰트 로드 성공: " + preferred);
        break;
      }
    }
    if (koreanFont != null) break;
  }
  
  // 폰트를 찾지 못한 경우 기본 폰트 사용
  if (koreanFont == null) {
    koreanFont = createFont("SansSerif", 32);
    println("기본 폰트 사용");
  }
  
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
  // 전시용 그라데이션 배경
  for (int i = 0; i <= height; i++) {
    float inter = map(i, 0, height, 0, 1);
    color c = lerpColor(color(15, 15, 25), color(25, 20, 35), inter);
    stroke(c);
    line(0, i, width, i);
  }

  // 1. 손 데이터 업데이트
  tracker.update();
  HandData currentHands = tracker.getHands();

  // 2. 게임 로직 업데이트
  game.update(currentHands);

  // 3. 게임 화면 그리기
  game.display();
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