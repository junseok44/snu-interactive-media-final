// =========================================
// Media Art Applet (Second Screen)
// =========================================

class ArtApplet extends PApplet {
  
  public void settings() {
    // 테스트 시에는 size(800, 600) 등으로 창 모드 사용
    // 실제 전시 시에는 fullScreen(2)로 두 번째 모니터 전체 화면 사용
    //fullScreen(2); 
    size(1280, 720);
  }

  public void setup() {
    background(0);
    noStroke();
  }

  public void draw() {
    // 전시용 그라데이션 배경
    for (int i = 0; i <= height; i++) {
      float inter = map(i, 0, height, 0, 1);
      color c = lerpColor(color(15, 15, 25), color(25, 20, 35), inter);
      stroke(c);
      line(0, i, width, i);
    }
    
    // 제목 배경 박스
    float titleBoxWidth = 500;
    float titleBoxHeight = 70;
    fill(0, 0, 0, 180);
    noStroke();
    rect(width/2 - titleBoxWidth/2 + 3, 38, titleBoxWidth, titleBoxHeight, 12);
    
    fill(40, 50, 70, 240);
    stroke(150, 180, 220, 200);
    strokeWeight(2);
    rect(width/2 - titleBoxWidth/2, 36, titleBoxWidth, titleBoxHeight, 12);
    
    // 제목 (그림자 효과)
    fill(255, 255, 255);
    textAlign(CENTER, CENTER);
    textSize(52);
    if (koreanFont != null) {
      textFont(koreanFont);
    }
    fill(0, 0, 0, 100);
    text("상위 3개 손모양", width/2 + 2, 71);
    fill(255, 255, 255);
    text("상위 3개 손모양", width/2, 70);
    noStroke();
    
    // 메인 앱의 데이터 매니저에서 상위 3개 종 가져오기
    HandSpecies[] top3 = data.getTop3();
    
    // 상위 3개 손모양을 가로로 배치 (간격 조정)
    float spacing = width / 4;
    float startX = spacing;
    float centerY = height / 2 + 50; // 중앙에서 약간 아래로 이동
    float handSize = 180; // 손모양 크기 증가
    
    for (int i = 0; i < 3; i++) {
      if (top3[i] == null) continue;
      
      float x = startX + i * spacing;
      float cardWidth = 300;
      float cardHeight = 500;
      
      // 카드 배경 (그림자)
      fill(0, 0, 0, 150);
      noStroke();
      rect(x - cardWidth/2 + 4, centerY - cardHeight/2 + 4, cardWidth, cardHeight, 15);
      
      // 카드 메인 배경
      fill(25, 30, 40, 240);
      stroke(100, 120, 150, 200);
      strokeWeight(2);
      rect(x - cardWidth/2, centerY - cardHeight/2, cardWidth, cardHeight, 15);
      
      // 순위 배지 배경
      float badgeSize = 80;
      color badgeColor;
      if (i == 0) {
        badgeColor = color(255, 215, 0); // 금색
        fill(80, 70, 30, 240);
      } else if (i == 1) {
        badgeColor = color(192, 192, 192); // 은색
        fill(60, 60, 60, 240);
      } else {
        badgeColor = color(205, 127, 50); // 동색
        fill(70, 50, 30, 240);
      }
      
      ellipse(x, centerY - handSize/2 - 100, badgeSize, badgeSize);
      stroke(badgeColor);
      strokeWeight(3);
      noFill();
      ellipse(x, centerY - handSize/2 - 100, badgeSize, badgeSize);
      
      // 순위 배지 텍스트
      pushStyle();
      textAlign(CENTER, CENTER);
      textSize(42);
      fill(badgeColor);
      text("#" + (i + 1), x, centerY - handSize/2 - 100);
      popStyle();
      
      // 손모양 그리기
      drawHandShape(top3[i].id, x, centerY, handSize);
      
      // 통계 정보 박스
      float statBoxWidth = cardWidth - 40;
      float statBoxHeight = 140;
      fill(0, 0, 0, 120);
      noStroke();
      rect(x - statBoxWidth/2, centerY + handSize/2 + 30, statBoxWidth, statBoxHeight, 10);
      
      fill(35, 40, 50, 220);
      stroke(120, 140, 160, 200);
      strokeWeight(2);
      rect(x - statBoxWidth/2, centerY + handSize/2 + 28, statBoxWidth, statBoxHeight, 10);
      
      // 통계 정보 표시
      pushStyle();
      textAlign(CENTER, CENTER);
      textSize(26);
      fill(255, 255, 255);
      if (koreanFont != null) {
        textFont(koreanFont);
      }
      
      // 승률
      float winRate = top3[i].matches > 0 ? (float)top3[i].wins / top3[i].matches * 100 : 0;
      fill(150, 220, 255);
      text("승률: " + nf(winRate, 0, 1) + "%", x, centerY + handSize/2 + 55);
      
      // 빈도수
      float frequency = data.totalGames > 0 ? (float)top3[i].matches / data.totalGames * 100 : 0;
      fill(150, 255, 200);
      text("빈도: " + nf(frequency, 0, 1) + "%", x, centerY + handSize/2 + 95);
      
      // ID
      textSize(20);
      fill(180, 180, 200);
      text("ID: " + top3[i].id, x, centerY + handSize/2 + 135);
      
      noStroke();
      popStyle();
    }
  }
  
  // 손모양을 시각적으로 그리는 함수 (GameManager와 동일)
  void drawHandShape(int handId, float x, float y, float size) {
    pushMatrix();
    translate(x, y);
    
    // 손가락 정보: 엄지(16), 검지(8), 중지(4), 약지(2), 새끼(1)
    boolean[] fingers = new boolean[5];
    fingers[0] = (handId & 16) != 0; // 엄지
    fingers[1] = (handId & 8) != 0;  // 검지
    fingers[2] = (handId & 4) != 0;  // 중지
    fingers[3] = (handId & 2) != 0;  // 약지
    fingers[4] = (handId & 1) != 0;  // 새끼
    
    // 전시용: 손모양 주변에 미묘한 글로우 효과 (큰 손모양에만)
    if (size > 40) {
      for (int i = 3; i >= 1; i--) {
        float glowSize = size * (1 + i * 0.05);
        fill(255, 220, 200, 20 / i);
        noStroke();
        ellipse(0, size * 0.15, glowSize * 0.5, glowSize * 0.35);
      }
    }
    
    noStroke();
    fill(255, 220, 200); // 살색
    
    // 손가락 길이와 두께
    float[] fingerLengths = {size * 0.15, size * 0.35, size * 0.38, size * 0.35, size * 0.25};
    float fingerWidth = size * 0.08;
    
    // 손가락 시작 위치 (손바닥 위쪽)
    float palmTop = size * 0.15 - (size * 0.35)/2;
    float fingerSpacing = size * 0.12;
    float startX = -fingerSpacing * 1.5;
    
    // 엄지 위치 계산
    float thumbX = startX - fingerSpacing * 1.2;
    float thumbY = palmTop + (size * 0.35) * 0.15;
    
    // 손바닥 (타원형)
    float palmWidth = size * 0.5;
    float palmHeight = size * 0.35;
    
    if (!fingers[0]) {
      ellipse(0, size * 0.15, palmWidth, palmHeight);
      ellipse(thumbX * 0.7, thumbY, palmWidth * 0.3, palmHeight * 0.6);
    } else {
      ellipse(0, size * 0.15, palmWidth, palmHeight);
    }
    
    // 검지, 중지, 약지, 새끼 손가락
    for (int i = 1; i < 5; i++) {
      float fingerX = startX + (i - 1) * fingerSpacing;
      float fingerBaseY = palmTop;
      
      if (fingers[i]) {
        rect(fingerX - fingerWidth/2, fingerBaseY - fingerLengths[i], fingerWidth, fingerLengths[i]);
        ellipse(fingerX, fingerBaseY - fingerLengths[i], fingerWidth * 1.2, fingerWidth * 1.2);
      } else {
        float bendY = palmTop + palmHeight * 0.3;
        ellipse(fingerX, fingerBaseY, fingerWidth, fingerWidth);
        ellipse(fingerX, bendY, fingerWidth * 0.8, fingerWidth * 0.8);
      }
    }
    
    // 엄지
    float thumbBaseX = thumbX;
    float thumbBaseY = thumbY;
    
    if (fingers[0]) {
      pushMatrix();
      translate(thumbBaseX, thumbBaseY);
      rotate(-PI * 0.35);
      
      fill(255, 220, 200);
      float thumbLength = fingerLengths[0];
      float thumbWidth = fingerWidth;
      rect(-thumbWidth/2, 0, thumbWidth, -thumbLength);
      ellipse(0, -thumbLength, thumbWidth * 1.2, thumbWidth * 1.2);
      ellipse(0, 0, thumbWidth * 1.1, thumbWidth * 1.1);
      
      popMatrix();
    } else {
      fill(255, 200, 180);
      ellipse(thumbBaseX, thumbBaseY, fingerWidth * 0.9, fingerWidth * 0.9);
      
      pushMatrix();
      translate(thumbBaseX + fingerWidth * 0.3, thumbBaseY + fingerWidth * 0.4);
      rotate(PI * 0.25);
      
      fill(255, 200, 180);
      float foldedThumbLength = fingerLengths[0] * 0.5;
      float foldedThumbWidth = fingerWidth * 0.7;
      rect(-foldedThumbWidth/2, -foldedThumbWidth * 0.2, foldedThumbWidth, foldedThumbLength);
      ellipse(0, foldedThumbLength - foldedThumbWidth * 0.2, foldedThumbWidth * 0.8, foldedThumbWidth * 0.8);
      
      popMatrix();
    }
    
    // 손목
    fill(255, 220, 200);
    rect(-palmWidth * 0.3, size * 0.15 + palmHeight/2, palmWidth * 0.6, size * 0.1);
    
    popMatrix();
  }
}
