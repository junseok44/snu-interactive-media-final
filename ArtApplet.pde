// =========================================
// Media Art Applet (Second Screen)
// =========================================

class ArtApplet extends PApplet {
  
  public void settings() {
    // 테스트 시에는 size(800, 600) 등으로 창 모드 사용
    // 실제 전시 시에는 fullScreen(2)로 두 번째 모니터 전체 화면 사용
    //fullScreen(2); 
    size(800,600);
  }

  public void setup() {
    background(0);
    noStroke();
  }

  public void draw() {
    // 약간의 잔상 효과를 위해 반투명 배경 덮기
    fill(0, 10);
    rect(0, 0, width, height);

    // 메인 앱의 데이터 매니저에서 상위 3개 종 가져오기
    // 실제 멀티스레드 환경에서는 동기화가 필요할 수 있습니다.
    HandSpecies[] top3 = data.getTop3();

    // 중앙에 융합된 '궁극의 손' 시각화 (추상적 표현 예시)
    translate(width/2, height/2);
    
    for (int i=0; i<3; i++) {
      if (top3[i] == null) continue;

      float radius = map(top3[i].score, 0, 1, 100, 400); // 점수에 따른 크기
      float angle = frameCount * 0.01 + (TWO_PI / 3 * i); // 회전
      
      // 순위에 따른 색상 (1위: 금, 2위: 은, 3위: 동 느낌)
      if(i==0) fill(255, 215, 0, 150);
      else if(i==1) fill(192, 192, 192, 150);
      else fill(205, 127, 50, 150);

      // 유기적인 움직임을 위한 노이즈
      float x = cos(angle) * 100 + noise(frameCount * 0.01 + i*10) * 50;
      float y = sin(angle) * 100 + noise(frameCount * 0.01 + i*20) * 50;
      
      ellipse(x, y, radius, radius);
    }
  }
}
