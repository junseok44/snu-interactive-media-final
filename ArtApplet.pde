// =========================================
// Media Art Applet (Second Screen)
// =========================================

class ArtApplet extends PApplet {
  
  // 애니메이션 변수
  float time = 0;
  float rotationAngle = 0;
  
  // 손모양 파티클들
  HandParticle[] particles = new HandParticle[32];
  
  public void settings() {
    // 테스트 시에는 size(800, 600) 등으로 창 모드 사용
    // 실제 전시 시에는 fullScreen(2)로 두 번째 모니터 전체 화면 사용
    //fullScreen(2); 
    size(1280, 720);
  }

  public void setup() {
    background(0);
    noStroke();
    
    // 모든 손모양 파티클 초기화
    for (int i = 0; i < 32; i++) {
      particles[i] = new HandParticle(i);
    }
  }

  public void draw() {
    time += 0.01;
    rotationAngle += 0.002;
    
    // 전시용 그라데이션 배경
    for (int i = 0; i <= height; i++) {
      float inter = map(i, 0, height, 0, 1);
      color c = lerpColor(color(15, 15, 25), color(25, 20, 35), inter);
      stroke(c);
      line(0, i, width, i);
    }
    
    // 제목 배경 박스
    float titleBoxWidth = 600;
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
    text("가위바위보의 진화", width/2 + 2, 71);
    fill(255, 255, 255);
    text("가위바위보의 진화", width/2, 70);
    noStroke();
    
    // 모든 손모양 데이터 업데이트 및 배치
    updateParticles();
    
    // 연결선 그리기 (유사한 점수를 가진 손모양들 연결)
    drawConnections();
    
    // 모든 손모양 파티클 그리기
    for (HandParticle p : particles) {
      p.update();
      p.display();
    }
    
    // 통계 정보 표시 (우측 하단)
    drawStatistics();
  }
  
  void updateParticles() {
    // 나선형 배치 계산
    float centerX = width / 2;
    float centerY = height / 2 + 30;
    float baseRadius = min(width, height) * 0.25;
    
    // 점수 기준으로 정렬
    ArrayList<HandSpecies> sorted = new ArrayList<HandSpecies>();
    for (HandSpecies s : data.species) {
      if (s.matches > 0) { // 최소 1번 이상 사용된 것만 표시
        sorted.add(s);
      }
    }
    sorted.sort((s1, s2) -> Float.compare(s2.score, s1.score));
    
    // 나선형으로 배치
    for (int i = 0; i < sorted.size(); i++) {
      HandSpecies species = sorted.get(i);
      HandParticle p = particles[species.id];
      
      // 나선 각도 (시간에 따라 회전)
      float angle = (TWO_PI / sorted.size()) * i + rotationAngle;
      float radius = baseRadius + i * 8; // 점수 순서대로 바깥쪽으로
      
      // 목표 위치
      float targetX = centerX + cos(angle) * radius;
      float targetY = centerY + sin(angle) * radius;
      
      // 부드러운 이동
      p.targetX = targetX;
      p.targetY = targetY;
      
      // 크기: 빈도에 비례
      float frequency = data.totalGames > 0 ? (float)species.matches / data.totalGames : 0;
      p.targetSize = map(frequency, 0, 1, 30, 120);
      
      // 색상: 승률에 비례
      float winRate = species.matches > 0 ? (float)species.wins / species.matches : 0;
      p.updateColor(winRate);
    }
  }
  
  void drawConnections() {
    // 상위 10개 손모양들 간의 연결선 그리기
    ArrayList<HandSpecies> sorted = new ArrayList<HandSpecies>();
    for (HandSpecies s : data.species) {
      if (s.matches > 0) {
        sorted.add(s);
      }
    }
    sorted.sort((s1, s2) -> Float.compare(s2.score, s1.score));
    
    int connectionCount = min(10, sorted.size());
    
    for (int i = 0; i < connectionCount; i++) {
      for (int j = i + 1; j < connectionCount; j++) {
        HandSpecies s1 = sorted.get(i);
        HandSpecies s2 = sorted.get(j);
        HandParticle p1 = particles[s1.id];
        HandParticle p2 = particles[s2.id];
        
        // 점수 차이가 작을수록 강한 연결
        float scoreDiff = abs(s1.score - s2.score);
        if (scoreDiff < 0.1) {
          float alpha = map(scoreDiff, 0, 0.1, 80, 20);
          stroke(150, 200, 255, alpha);
          strokeWeight(1);
          line(p1.x, p1.y, p2.x, p2.y);
        }
      }
    }
  }
  
  void drawStatistics() {
    // 우측 하단에 통계 정보 표시
    float boxWidth = 250;
    float boxHeight = 140; // 높이 증가 (120 -> 140)
    float boxX = width - boxWidth - 20;
    float boxY = height - boxHeight - 20;
    
    // 배경 박스
    fill(0, 0, 0, 150);
    noStroke();
    rect(boxX + 3, boxY + 3, boxWidth, boxHeight, 10);
    
    fill(25, 30, 40, 220);
    stroke(100, 120, 150, 200);
    strokeWeight(2);
    rect(boxX, boxY, boxWidth, boxHeight, 10);
    
    // 통계 텍스트
    pushStyle();
    textAlign(LEFT, TOP);
    textSize(18);
    fill(255, 255, 255);
    if (koreanFont != null) {
      textFont(koreanFont);
    }
    
    int activeSpecies = 0;
    for (HandSpecies s : data.species) {
      if (s.matches > 0) activeSpecies++;
    }
    
    // 텍스트 간격 조정 (더 넓게)
    text("활성 손모양: " + activeSpecies + " / 32", boxX + 15, boxY + 15);
    text("총 게임 수: " + data.totalGames, boxX + 15, boxY + 50);
    
    if (data.totalGames > 0) {
      HandSpecies[] top3 = data.getTop3();
      if (top3[0] != null && top3[0].matches > 0) {
        float topWinRate = (float)top3[0].wins / top3[0].matches * 100;
        text("최고 승률: " + nf(topWinRate, 0, 1) + "%", boxX + 15, boxY + 85);
      }
    }
    
    popStyle();
  }
  
  // 손모양 파티클 클래스
  class HandParticle {
    int handId;
    float x, y;
    float targetX, targetY;
    float size, targetSize;
    color particleColor;
    float pulsePhase;
    
    HandParticle(int id) {
      this.handId = id;
      this.x = width / 2;
      this.y = height / 2;
      this.targetX = x;
      this.targetY = y;
      this.size = 50;
      this.targetSize = 50;
      this.particleColor = color(150, 200, 255);
      this.pulsePhase = random(TWO_PI);
    }
    
    void update() {
      // 부드러운 위치 이동
      x = lerp(x, targetX, 0.1);
      y = lerp(y, targetY, 0.1);
      size = lerp(size, targetSize, 0.1);
      
      // 펄스 효과
      pulsePhase += 0.05;
    }
    
    void updateColor(float winRate) {
      // 승률에 따라 색상 변경
      // 낮은 승률: 차분한 파란색
      // 높은 승률: 밝은 금색/주황색
      if (winRate < 0.3) {
        particleColor = lerpColor(
          color(80, 120, 180),
          color(120, 160, 220),
          winRate / 0.3
        );
      } else if (winRate < 0.6) {
        particleColor = lerpColor(
          color(120, 160, 220),
          color(200, 180, 120),
          (winRate - 0.3) / 0.3
        );
      } else {
        particleColor = lerpColor(
          color(200, 180, 120),
          color(255, 200, 100),
          (winRate - 0.6) / 0.4
        );
      }
    }
    
    void display() {
      pushMatrix();
      translate(x, y);
      
      // 펄스 효과로 크기 조정
      float pulseSize = size * (1 + sin(pulsePhase) * 0.1);
      
      // 글로우 효과
      for (int i = 3; i >= 1; i--) {
        float glowSize = pulseSize * (1 + i * 0.15);
        color glowColor = color(
          red(particleColor),
          green(particleColor),
          blue(particleColor),
          30 / i
        );
        fill(glowColor);
        noStroke();
        ellipse(0, 0, glowSize, glowSize);
      }
      
      // 손모양 그리기 (색상 적용)
      drawHandShape(handId, 0, 0, pulseSize, particleColor);
      
      popMatrix();
    }
  }
  
  // 손모양을 시각적으로 그리는 함수 (색상 파라미터 추가)
  void drawHandShape(int handId, float x, float y, float size, color handColor) {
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
    // 승률에 따른 색상 적용 (밝기 조정)
    // RGB에서 밝기 계산: (R*0.299 + G*0.587 + B*0.114) / 255
    float brightness = (red(handColor) * 0.299 + green(handColor) * 0.587 + blue(handColor) * 0.114) / 255.0;
    
    // 기본 손바닥 색상
    fill(
      lerp(150, 255, brightness),
      lerp(180, 220, brightness),
      lerp(200, 200, brightness)
    );
    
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
      
      // brightness 변수 재사용 (이미 위에서 선언됨)
      fill(
        lerp(150, 255, brightness),
        lerp(180, 220, brightness),
        lerp(200, 200, brightness)
      );
      float thumbLength = fingerLengths[0];
      float thumbWidth = fingerWidth;
      rect(-thumbWidth/2, 0, thumbWidth, -thumbLength);
      ellipse(0, -thumbLength, thumbWidth * 1.2, thumbWidth * 1.2);
      ellipse(0, 0, thumbWidth * 1.1, thumbWidth * 1.1);
      
      popMatrix();
    } else {
      // brightness 변수 재사용 (이미 위에서 선언됨)
      fill(
        lerp(150, 255, brightness),
        lerp(180, 200, brightness),
        lerp(180, 180, brightness)
      );
      ellipse(thumbBaseX, thumbBaseY, fingerWidth * 0.9, fingerWidth * 0.9);
      
      pushMatrix();
      translate(thumbBaseX + fingerWidth * 0.3, thumbBaseY + fingerWidth * 0.4);
      rotate(PI * 0.25);
      
      fill(
        lerp(150, 255, brightness),
        lerp(180, 200, brightness),
        lerp(180, 180, brightness)
      );
      float foldedThumbLength = fingerLengths[0] * 0.5;
      float foldedThumbWidth = fingerWidth * 0.7;
      rect(-foldedThumbWidth/2, -foldedThumbWidth * 0.2, foldedThumbWidth, foldedThumbLength);
      ellipse(0, foldedThumbLength - foldedThumbWidth * 0.2, foldedThumbWidth * 0.8, foldedThumbWidth * 0.8);
      
      popMatrix();
    }
    
    // 손목
    // brightness 변수 재사용 (이미 위에서 선언됨)
    fill(
      lerp(150, 255, brightness),
      lerp(180, 220, brightness),
      lerp(200, 200, brightness)
    );
    rect(-palmWidth * 0.3, size * 0.15 + palmHeight/2, palmWidth * 0.6, size * 0.1);
    
    popMatrix();
  }
}
