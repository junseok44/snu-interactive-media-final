// =========================================
// Game Manager
// =========================================

class GameManager {
  // 게임 상태 상수
  final int STATE_IDLE = 0;
  final int STATE_RULE = 1;
  final int STATE_READY = 2;
  final int STATE_MATCH = 3;
  final int STATE_RESULT = 4;
  final int STATE_FINAL_RESULT = 5;

  int state = STATE_IDLE;
  int[] currentRules = new int[3]; // [0]> [1], [1]> [2], [2]> [0]
  int p1_score = 0, p2_score = 0;
  int currentSet = 1;
  final int MAX_SET = 5;

  long timerStart = 0; // 타이머용
  HandData currentHands; // 현재 손 데이터 저장용
  HandData resultHands; // 판정 시점의 손 모양 (결과 화면에 고정 표시용)
  String lastResult = ""; // 마지막 세트 결과 ("P1 승리", "P2 승리", "무효", "무승부")
  long readyStartTime = 0; // 양쪽이 모두 준비된 시점
  long noInputStartTime = 0; // 둘 다 입력이 없기 시작한 시점

  void update(HandData hands) {
    currentHands = hands; // 현재 손 데이터 저장
    switch(state) {
      case STATE_IDLE:
        // 양손이 모두 인식되고 최소 3초가 지났으면 게임 시작
        if (hands.p1_id != -1 && hands.p2_id != -1) {
          if (millis() - timerStart >= 3000) {
            startGame();
          }
        } else {
          // 손이 인식되지 않으면 타이머 리셋
          timerStart = millis();
        }
        break;
      case STATE_RULE:
        // 입력이 있는지 확인 (손이 인식되고 룰에 있는 손모양인지)
        boolean p1_hasInput = false, p2_hasInput = false;
        boolean p1_ready = false, p2_ready = false;
        
        if (hands.p1_id != -1) {
          p1_hasInput = true; // 손이 인식됨
          for (int i = 0; i < 3; i++) {
            if (currentRules[i] == hands.p1_id) {
              p1_ready = true;
              break;
            }
          }
        }
        if (hands.p2_id != -1) {
          p2_hasInput = true; // 손이 인식됨
          for (int i = 0; i < 3; i++) {
            if (currentRules[i] == hands.p2_id) {
              p2_ready = true;
              break;
            }
          }
        }
        
        // 둘 중 하나라도 입력이 있으면 타이머 리셋
        if (p1_hasInput || p2_hasInput) {
          noInputStartTime = 0; // 입력이 있으면 리셋
        } else {
          // 둘 다 입력이 없을 때
          if (noInputStartTime == 0) {
            // 처음으로 둘 다 입력이 없게 된 시점 기록
            noInputStartTime = millis();
          }
          // 3초 대기 후 20초 카운트다운 시작
          long elapsedSinceNoInput = millis() - noInputStartTime;
          if (elapsedSinceNoInput >= 3000) {
            // 3초 지난 후 20초 카운트다운
            long countdownElapsed = elapsedSinceNoInput - 3000;
            if (countdownElapsed >= 20000) {
              // 총 23초(3초 대기 + 20초 카운트다운) 지나면 초기화면으로
              resetGame();
              break;
            }
          }
        }
        
        // 양 플레이어가 모두 룰에 있는 손모양을 취했는지 확인
        // 둘 다 준비되면 다음 단계로 (최소 3초 대기)
        if (p1_ready && p2_ready) {
          // 양쪽이 모두 준비된 시점 기록
          if (readyStartTime == 0) {
            readyStartTime = millis();
          }
          // 준비 완료 후 최소 3초가 지났는지 확인
          if (millis() - readyStartTime >= 3000) {
            state = STATE_READY;
            timerStart = millis();
            readyStartTime = 0; // 리셋
            noInputStartTime = 0; // 리셋
          }
        } else {
          // 준비가 안 되면 준비 시작 시간 리셋
          readyStartTime = 0;
        }
        break;
      case STATE_READY:
        // 5, 4, 3, 2, 1 카운트다운 (5초)
        if (millis() - timerStart > 5000) {
          state = STATE_MATCH;
          timerStart = millis(); // STATE_MATCH 타이머 시작
        }
        break;
      case STATE_MATCH:
        // 순간 포착 및 판정 (0.5초간 손모양 표시 후 판정)
        if (millis() - timerStart > 500) {
          // 판정 시점의 손 모양을 저장 (결과 화면에 고정 표시하기 위해)
          resultHands = new HandData();
          resultHands.p1_id = hands.p1_id;
          resultHands.p2_id = hands.p2_id;
          judge(hands.p1_id, hands.p2_id);
          state = STATE_RESULT;
          timerStart = millis();
        }
        break;
      case STATE_RESULT:
        if (millis() - timerStart > 2000) { // 2초간 결과 보여주기
          if (currentSet >= MAX_SET) {
             // 5세트 종료 -> 최종 결과 표시
             state = STATE_FINAL_RESULT;
             timerStart = millis();
          } else {
             // 다음 세트
             currentSet++;
             state = STATE_READY;
             timerStart = millis();
          }
        }
        break;
      case STATE_FINAL_RESULT:
        // 최종 결과를 5초간 표시한 후 초기화
        if (millis() - timerStart > 5000) {
          resetGame();
        }
        break;
    }
  }

  void startGame() {
    // 32개 중 랜덤 3개 뽑기 (중복 없이)
    IntList deck = new IntList();
    for(int i=0; i<32; i++) deck.append(i);
    deck.shuffle();
    currentRules[0] = deck.get(0); // 가위 역할
    currentRules[1] = deck.get(1); // 보 역할
    currentRules[2] = deck.get(2); // 바위 역할
    // 상성: [0] 이김 [1], [1] 이김 [2], [2] 이김 [0]
    
    p1_score = 0; p2_score = 0;
    currentSet = 1;
    lastResult = "";
    readyStartTime = 0; // 준비 시작 시간 리셋
    noInputStartTime = 0; // 입력 없음 시작 시간 리셋
    state = STATE_RULE;
    timerStart = millis();
  }
  
  void resetGame() {
      state = STATE_IDLE;
      timerStart = millis(); // 초기화면 타이머 시작
      readyStartTime = 0; // 준비 시작 시간 리셋
      noInputStartTime = 0; // 입력 없음 시작 시간 리셋
      resultHands = null; // 판정 시점 손 모양 초기화
  }

  void judge(int h1, int h2) {
    // 1. 유효성 검사 (룰에 있는 손인가?)
    int h1_idx = -1, h2_idx = -1;
    for(int i=0; i<3; i++) {
        if(currentRules[i] == h1) h1_idx = i;
        if(currentRules[i] == h2) h2_idx = i;
    }
    
    // 둘 중 하나라도 룰에 없거나 인식이 안됐으면 무효
    if (h1_idx == -1 || h2_idx == -1) {
        println("무효 (유효하지 않은 손모양)");
        lastResult = "무효";
        data.recordDraw(h1, h2); 
        return; 
    }
    
    // 2. 승패 판정
    if (h1_idx == h2_idx) {
        println("무승부 (같은 손모양)");
        lastResult = "무승부";
        data.recordDraw(h1, h2);
    } else if ((h1_idx == 0 && h2_idx == 1) || (h1_idx == 1 && h2_idx == 2) || (h1_idx == 2 && h2_idx == 0)) {
        // P1 승리
        p1_score++;
        lastResult = "플레이어 1 승리";
        data.recordMatch(h1, h2); // h1 승, h2 패
        println("플레이어 1 승리 - 세트 " + currentSet);
    } else {
        // P2 승리
        p2_score++;
        lastResult = "플레이어 2 승리";
        data.recordMatch(h2, h1); // h2 승, h1 패
        println("플레이어 2 승리 - 세트 " + currentSet);
    }
  }

  // 손모양 타입을 반환하는 함수 (A, B, C, 또는 "무효")
  String getHandType(int handId) {
    if (handId == -1) {
      return "인식 안됨";
    }
    for (int i = 0; i < 3; i++) {
      if (currentRules[i] == handId) {
        if (i == 0) return "A 타입";
        if (i == 1) return "B 타입";
        if (i == 2) return "C 타입";
      }
    }
    return "무효";
  }

  // 손모양을 시각적으로 그리는 함수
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
    float[] fingerLengths = {size * 0.15, size * 0.35, size * 0.38, size * 0.35, size * 0.25}; // 엄지(짧게), 검지, 중지, 약지, 새끼
    float fingerWidth = size * 0.08;
    
    // 손가락 시작 위치 (손바닥 위쪽)
    float palmTop = size * 0.15 - (size * 0.35)/2;
    float fingerSpacing = size * 0.12;
    float startX = -fingerSpacing * 1.5; // 중지 기준으로 좌우 대칭
    
    // 엄지 위치 계산 (손바닥 모양 조정에 사용)
    float thumbX = startX - fingerSpacing * 1.2;
    float thumbY = palmTop + (size * 0.35) * 0.15;
    
    // 손바닥 (타원형) - 엄지가 접혔을 때는 왼쪽이 더 둥글게
    float palmWidth = size * 0.5;
    float palmHeight = size * 0.35;
    
    // 엄지가 접혔을 때는 손바닥 왼쪽을 더 둥글게 그려서 엄지가 없다는 것을 명확히 함
    if (!fingers[0]) {
      // 접힌 엄지: 손바닥 왼쪽을 더 둥글게 (엄지 위치를 덮도록)
      ellipse(0, size * 0.15, palmWidth, palmHeight);
      // 왼쪽 부분을 추가로 그려서 엄지 위치를 완전히 덮음
      ellipse(thumbX * 0.7, thumbY, palmWidth * 0.3, palmHeight * 0.6);
    } else {
      // 펴진 엄지: 일반 손바닥 모양
      ellipse(0, size * 0.15, palmWidth, palmHeight);
    }
    
    // 검지, 중지, 약지, 새끼 손가락 (위로)
    for (int i = 1; i < 5; i++) {
      float fingerX = startX + (i - 1) * fingerSpacing;
      float fingerBaseY = palmTop;
      
      if (fingers[i]) {
        // 펴진 손가락: 위로 직선
        rect(fingerX - fingerWidth/2, fingerBaseY - fingerLengths[i], fingerWidth, fingerLengths[i]);
        // 손가락 끝 (둥근 모양)
        ellipse(fingerX, fingerBaseY - fingerLengths[i], fingerWidth * 1.2, fingerWidth * 1.2);
      } else {
        // 접힌 손가락: 손바닥 안으로
        float bendY = palmTop + palmHeight * 0.3;
        // 손가락 관절 부분
        ellipse(fingerX, fingerBaseY, fingerWidth, fingerWidth);
        // 접힌 부분 (손바닥 안쪽)
        ellipse(fingerX, bendY, fingerWidth * 0.8, fingerWidth * 0.8);
      }
    }
    
    // 엄지 (옆으로, 약간 아래) - 이미 위에서 계산됨
    float thumbBaseX = thumbX;
    float thumbBaseY = thumbY;
    
    if (fingers[0]) {
      // 펴진 엄지: 옆으로 (왼쪽으로 뻗어나감) - 적절한 크기로
      pushMatrix();
      translate(thumbBaseX, thumbBaseY);
      rotate(-PI * 0.35); // 왼쪽으로 기울임 (각도 조정)
      
      // 엄지 본체 (원래 크기로 조정)
      fill(255, 220, 200);
      float thumbLength = fingerLengths[0]; // 원래 길이 사용
      float thumbWidth = fingerWidth; // 원래 두께 사용
      rect(-thumbWidth/2, 0, thumbWidth, -thumbLength);
      
      // 엄지 끝 (적절한 크기)
      ellipse(0, -thumbLength, thumbWidth * 1.2, thumbWidth * 1.2);
      
      // 엄지 관절 부분
      ellipse(0, 0, thumbWidth * 1.1, thumbWidth * 1.1);
      
      popMatrix();
    } else {
      // 접힌 엄지: 손바닥 안쪽에 작게 그리기
      fill(255, 200, 180); // 약간 다른 색으로 구분
      
      // 접힌 엄지 관절 (손바닥 옆쪽)
      ellipse(thumbBaseX, thumbBaseY, fingerWidth * 0.9, fingerWidth * 0.9);
      
      // 접힌 엄지 본체 (손바닥 안쪽으로 구부러진 모양, 작게)
      pushMatrix();
      translate(thumbBaseX + fingerWidth * 0.3, thumbBaseY + fingerWidth * 0.4);
      rotate(PI * 0.25); // 약간 기울여서 접힌 느낌
      
      // 접힌 엄지 본체 (작고 짧은 형태)
      fill(255, 200, 180);
      float foldedThumbLength = fingerLengths[0] * 0.5; // 접힌 엄지는 짧게
      float foldedThumbWidth = fingerWidth * 0.7; // 접힌 엄지는 얇게
      rect(-foldedThumbWidth/2, -foldedThumbWidth * 0.2, foldedThumbWidth, foldedThumbLength);
      // 접힌 엄지 끝
      ellipse(0, foldedThumbLength - foldedThumbWidth * 0.2, foldedThumbWidth * 0.8, foldedThumbWidth * 0.8);
      
      popMatrix();
    }
    
    // 손목 (아래쪽)
    fill(255, 220, 200);
    rect(-palmWidth * 0.3, size * 0.15 + palmHeight/2, palmWidth * 0.6, size * 0.1);
    
    popMatrix();
  }
  
  // 상성표를 그리는 함수
  void drawRuleChart(float x, float y, float width, float height) {
    pushStyle();
    
    // 그림자 효과
    fill(0, 0, 0, 150);
    noStroke();
    rect(x - width/2 + 4, y - height/2 + 4, width, height, 15);
    
    // 메인 배경 (그라데이션 효과를 위한 여러 레이어)
    fill(20, 25, 35, 240);
    stroke(80, 100, 140, 200);
    strokeWeight(2);
    rect(x - width/2, y - height/2, width, height, 15);
    
    // 내부 하이라이트
    fill(40, 50, 65, 100);
    noStroke();
    rect(x - width/2 + 5, y - height/2 + 5, width - 10, 30, 10);
    
    fill(255, 255, 255);
    textAlign(CENTER, CENTER);
    textSize(22);
    if (koreanFont != null) {
      textFont(koreanFont);
    }
    
    // 제목 (그림자 효과)
    fill(0, 0, 0, 100);
    text("상성표", x + 1, y - height/2 + 21);
    fill(255, 255, 255);
    text("상성표", x, y - height/2 + 20);
    
    float spacing = height / 3.5;
    float handSize = 40;
    
    // 상성 관계 표시
    float y1 = y - spacing * 0.8;
    float y2 = y;
    float y3 = y + spacing * 0.8;
    
    // [0] > [1]
    drawHandShape(currentRules[0], x - width/3, y1, handSize);
    textSize(36);
    fill(255, 200, 100);
    text(">", x, y1);
    drawHandShape(currentRules[1], x + width/3, y1, handSize);
    
    // [1] > [2]
    drawHandShape(currentRules[1], x - width/3, y2, handSize);
    textSize(36);
    fill(255, 200, 100);
    text(">", x, y2);
    drawHandShape(currentRules[2], x + width/3, y2, handSize);
    
    // [2] > [0]
    drawHandShape(currentRules[2], x - width/3, y3, handSize);
    textSize(36);
    fill(255, 200, 100);
    text(">", x, y3);
    drawHandShape(currentRules[0], x + width/3, y3, handSize);
    
    noStroke();
    popStyle();
  }

  // 플레이어 점수 표시 함수
  void drawPlayerScores() {
    pushStyle();
    textAlign(CENTER, CENTER);
    
    // 플레이어 2 점수 박스 (왼쪽)
    float p2X = width * 0.15;
    float p2Y = 50;
    float boxWidth = 180;
    float boxHeight = 80;
    float boxTop = p2Y - boxHeight/2;
    float boxCenter = p2Y;
    float boxBottom = p2Y + boxHeight/2;
    
    // 배경 박스 (그림자 효과)
    fill(0, 0, 0, 180);
    noStroke();
    rect(p2X - boxWidth/2 + 3, boxTop + 3, boxWidth, boxHeight, 12);
    
    // 메인 박스
    fill(30, 40, 80, 220);
    stroke(100, 150, 255, 200);
    strokeWeight(2);
    rect(p2X - boxWidth/2, boxTop, boxWidth, boxHeight, 12);
    
    // 플레이어 2 텍스트 (박스 상단 1/3 지점)
    textSize(18);
    fill(200, 220, 255);
    if (koreanFont != null) {
      textFont(koreanFont);
    }
    text("플레이어 2", p2X, boxTop + boxHeight * 0.25);
    
    // 플레이어 2 점수 (박스 하단 1/3 지점)
    textSize(42);
    fill(100, 150, 255);
    text(str(p2_score), p2X, boxTop + boxHeight * 0.75);
    
    // 플레이어 1 점수 박스 (오른쪽)
    float p1X = width * 0.85;
    float p1Y = 50;
    float p1BoxTop = p1Y - boxHeight/2;
    float p1BoxCenter = p1Y;
    float p1BoxBottom = p1Y + boxHeight/2;
    
    // 배경 박스 (그림자 효과)
    fill(0, 0, 0, 180);
    noStroke();
    rect(p1X - boxWidth/2 + 3, p1BoxTop + 3, boxWidth, boxHeight, 12);
    
    // 메인 박스
    fill(40, 80, 30, 220);
    stroke(150, 255, 100, 200);
    strokeWeight(2);
    rect(p1X - boxWidth/2, p1BoxTop, boxWidth, boxHeight, 12);
    
    // 플레이어 1 텍스트 (박스 상단 1/3 지점)
    textSize(18);
    fill(220, 255, 200);
    if (koreanFont != null) {
      textFont(koreanFont);
    }
    text("플레이어 1", p1X, p1BoxTop + boxHeight * 0.25);
    
    // 플레이어 1 점수 (박스 하단 1/3 지점)
    textSize(42);
    fill(150, 255, 100);
    text(str(p1_score), p1X, p1BoxTop + boxHeight * 0.75);
    
    noStroke();
    popStyle();
  }

  void display() {
    // 게임 진행 중일 때 플레이어 점수 표시 (STATE_RULE 제외)
    if (state != STATE_IDLE && state != STATE_FINAL_RESULT && state != STATE_RULE) {
      drawPlayerScores();
    }
    // STATE_READY와 STATE_MATCH일 때 상성표 표시 (카운트다운 밑에 중앙, 위치 통일)
    if (state == STATE_READY || state == STATE_MATCH) {
      drawRuleChart(width/2, height/2 + 250, 280, 200);
    }
    
    textAlign(CENTER, CENTER);
    textSize(32);
    fill(255);
    // 한글 폰트 설정
    if (koreanFont != null) {
      textFont(koreanFont);
    }

    switch(state) {
      case STATE_IDLE: {
        // 메인 제목 (그림자 효과) - 위로 올림
        textSize(56);
        fill(0, 0, 0, 150);
        text("the evolution of 가위바위보", width/2 + 2, height/2 - 220);
        fill(255, 255, 255);
        if (koreanFont != null) {
          textFont(koreanFont);
        }
        text("the evolution of 가위바위보", width/2, height/2 - 222);
        
        // 설명 텍스트 (더 세련된 스타일) - 위로 올림
        textSize(22);
        fill(220, 220, 240);
        text("플레이어 1과 플레이어 2가\n각각 한 손씩 들어 게임을 시작하세요.", width/2, height/2 - 130);
        
        textSize(18);
        fill(255, 200, 100);
        text("⚠ 손바닥이 카메라를 향하도록 손을 들어주세요", width/2, height/2 - 80);
        
        // 손 인식 상태 표시 (플레이어 1 오른쪽, 플레이어 2 왼쪽)
        if (currentHands != null) {
          boolean p1Detected = currentHands.p1_id != -1;
          boolean p2Detected = currentHands.p2_id != -1;
          
          float boxSize = 150;
          float spacing = 250;
          
          // 플레이어 2 (왼쪽) - 위로 올림
          float p2X = width/2 - spacing;
          float p2Y = height/2 + 80;
          
          // 플레이어 2 박스 배경 (그림자)
          fill(0, 0, 0, 120);
          noStroke();
          rect(p2X - boxSize/2 + 3, p2Y - boxSize/2 + 3, boxSize, boxSize, 12);
          
          // 플레이어 2 박스 메인
          if (p2Detected) {
            fill(30, 50, 80, 220);
            stroke(100, 180, 255, 255);
            strokeWeight(3);
          } else {
            fill(40, 35, 30, 180);
            stroke(255, 180, 100, 200);
            strokeWeight(2);
          }
          rect(p2X - boxSize/2, p2Y - boxSize/2, boxSize, boxSize, 12);
          noStroke();
          
          // 플레이어 2 텍스트
          textSize(22);
          if (p2Detected) {
            fill(180, 220, 255);
          } else {
            fill(200, 180, 150);
          }
          text("플레이어 2", p2X, p2Y - boxSize/2 - 25);
          
          // 플레이어 2 상태
          textSize(18);
          if (p2Detected) {
            fill(150, 220, 255);
            text("인식됨", p2X, p2Y + boxSize/2 + 25);
            if (currentHands.p2_id != -1) {
              drawHandShape(currentHands.p2_id, p2X, p2Y, 50);
            }
          } else {
            fill(200, 150, 100);
            text("미인식", p2X, p2Y);
          }
          
          // 플레이어 1 (오른쪽) - 위로 올림
          float p1X = width/2 + spacing;
          float p1Y = height/2 + 80;
          
          // 플레이어 1 박스 배경 (그림자)
          fill(0, 0, 0, 120);
          noStroke();
          rect(p1X - boxSize/2 + 3, p1Y - boxSize/2 + 3, boxSize, boxSize, 12);
          
          // 플레이어 1 박스 메인
          if (p1Detected) {
            fill(30, 80, 40, 220);
            stroke(100, 255, 150, 255);
            strokeWeight(3);
          } else {
            fill(40, 35, 30, 180);
            stroke(255, 180, 100, 200);
            strokeWeight(2);
          }
          rect(p1X - boxSize/2, p1Y - boxSize/2, boxSize, boxSize, 12);
          noStroke();
          
          // 플레이어 1 텍스트
          textSize(22);
          if (p1Detected) {
            fill(180, 255, 200);
          } else {
            fill(200, 180, 150);
          }
          text("플레이어 1", p1X, p1Y - boxSize/2 - 25);
          
          // 플레이어 1 상태
          textSize(18);
          if (p1Detected) {
            fill(150, 255, 180);
            text("인식됨", p1X, p1Y + boxSize/2 + 25);
            if (currentHands.p1_id != -1) {
              drawHandShape(currentHands.p1_id, p1X, p1Y, 50);
            }
          } else {
            fill(200, 150, 100);
            text("미인식", p1X, p1Y);
          }
          
          // 양손 모두 인식되었을 때 카운트다운 표시 - 화면 하단에 배치
          if (p1Detected && p2Detected) {
            // 배경 박스 - 화면 하단에 여유 공간 두고 배치
            float msgWidth = 500;
            float msgHeight = 50;
            float msgY = height - 80; // 화면 하단에서 80px 위
            
            fill(0, 0, 0, 180);
            noStroke();
            rect(width/2 - msgWidth/2 + 3, msgY - msgHeight/2 + 3, msgWidth, msgHeight, 10);
            
            fill(30, 80, 50, 240);
            stroke(100, 255, 150, 255);
            strokeWeight(2);
            rect(width/2 - msgWidth/2, msgY - msgHeight/2, msgWidth, msgHeight, 10);
            
            textSize(22);
            fill(200, 255, 220);
            textAlign(CENTER, CENTER);
            int elapsed = (int)((millis() - timerStart) / 1000);
            int remaining = 3 - elapsed;
            if (remaining > 0) {
              text("양손 인식됨 (" + remaining + "초뒤 시작합니다.)", width/2, msgY);
            } else {
              text("양손 인식됨 (곧 시작합니다.)", width/2, msgY);
            }
            noStroke();
          }
        }
        break;
      }
      case STATE_RULE: {
        // 플레이어 준비 상태 확인
        boolean p1_ready = false, p2_ready = false;
        boolean p1_hasInput = false, p2_hasInput = false;
        
        if (currentHands != null && currentHands.p1_id != -1) {
          p1_hasInput = true;
          for (int i = 0; i < 3; i++) {
            if (currentRules[i] == currentHands.p1_id) {
              p1_ready = true;
              break;
            }
          }
        }
        if (currentHands != null && currentHands.p2_id != -1) {
          p2_hasInput = true;
          for (int i = 0; i < 3; i++) {
            if (currentRules[i] == currentHands.p2_id) {
              p2_ready = true;
              break;
            }
          }
        }
        
        // 제목 표시 (그림자 효과)
        textSize(40);
        fill(0, 0, 0, 150);
        text("이번 게임의 룰", width/2 + 2, 62);
        fill(255, 255, 255);
        if (koreanFont != null) {
          textFont(koreanFont);
        }
        text("이번 게임의 룰", width/2, 60);
        
        // 설명 문구
        textSize(22);
        fill(220, 220, 240);
        text("각 플레이어는 아래 3개 손모양 중 하나를 취하세요.", width/2, 100);
        
        // 상성표 표시 (설명 문구 아래, 충분한 간격)
        drawRuleChart(width/2, 240, 280, 200);
        
        // 플레이어 2 (왼쪽)
        float p2X = width/2 - 200;
        float p2Y = height/2 + 80;
        float handBoxSize = 120;
        
        // 플레이어 2 박스 배경 (그림자)
        fill(0, 0, 0, 120);
        noStroke();
        rect(p2X - handBoxSize/2 + 3, p2Y - handBoxSize/2 + 3, handBoxSize, handBoxSize, 12);
        
        // 테두리 그리기 (개별적으로 준비되었으면 녹색, 아니면 회색)
        if (p2_ready) {
          fill(30, 50, 80, 220);
          stroke(100, 180, 255, 255);
          strokeWeight(4);
        } else {
          fill(25, 25, 30, 200);
          stroke(100, 100, 120, 180);
          strokeWeight(2);
        }
        rect(p2X - handBoxSize/2, p2Y - handBoxSize/2, handBoxSize, handBoxSize, 12);
        noStroke();
        
        textSize(20);
        if (p2_ready) {
          fill(180, 220, 255);
        } else {
          fill(180, 180, 200);
        }
        text("플레이어 2", p2X, p2Y - handBoxSize/2 - 20);
        
        if (currentHands != null && currentHands.p2_id != -1) {
          drawHandShape(currentHands.p2_id, p2X, p2Y, 60);
          String p2Type = getHandType(currentHands.p2_id);
          textSize(16);
          if (p2Type.equals("무효")) {
            fill(255, 165, 0);
          } else {
            fill(255);
          }
          text(p2Type, p2X, p2Y + handBoxSize/2 + 20);
        } else {
          textSize(16);
          fill(150);
          text("대기 중", p2X, p2Y);
        }
        
        // 플레이어 1 (오른쪽)
        float p1X = width/2 + 200;
        float p1Y = height/2 + 80;
        
        // 플레이어 1 박스 배경 (그림자)
        fill(0, 0, 0, 120);
        noStroke();
        rect(p1X - handBoxSize/2 + 3, p1Y - handBoxSize/2 + 3, handBoxSize, handBoxSize, 12);
        
        // 테두리 그리기 (개별적으로 준비되었으면 녹색, 아니면 회색)
        if (p1_ready) {
          fill(30, 80, 40, 220);
          stroke(100, 255, 150, 255);
          strokeWeight(4);
        } else {
          fill(25, 25, 30, 200);
          stroke(100, 100, 120, 180);
          strokeWeight(2);
        }
        rect(p1X - handBoxSize/2, p1Y - handBoxSize/2, handBoxSize, handBoxSize, 12);
        noStroke();
        
        textSize(20);
        if (p1_ready) {
          fill(180, 255, 200);
        } else {
          fill(180, 180, 200);
        }
        text("플레이어 1", p1X, p1Y - handBoxSize/2 - 20);
        
        if (currentHands != null && currentHands.p1_id != -1) {
          drawHandShape(currentHands.p1_id, p1X, p1Y, 60);
          String p1Type = getHandType(currentHands.p1_id);
          textSize(16);
          if (p1Type.equals("무효")) {
            fill(255, 165, 0);
          } else {
            fill(255);
          }
          text(p1Type, p1X, p1Y + handBoxSize/2 + 20);
        } else {
          textSize(16);
          fill(150);
          text("대기 중", p1X, p1Y);
        }
        
        // 준비 완료 메시지 또는 타이머 메시지 표시
        float msgBoxWidth = 600;
        float msgBoxHeight = 50;
        float msgY = height - 60;
        
        if (p1_ready && p2_ready) {
          // 배경 박스 (그림자)
          fill(0, 0, 0, 150);
          noStroke();
          rect(width/2 - msgBoxWidth/2 + 3, msgY - msgBoxHeight/2 + 3, msgBoxWidth, msgBoxHeight, 10);
          
          // 메인 박스
          fill(30, 80, 50, 240);
          stroke(100, 255, 150, 255);
          strokeWeight(2);
          rect(width/2 - msgBoxWidth/2, msgY - msgBoxHeight/2, msgBoxWidth, msgBoxHeight, 10);
          
          textSize(22);
          fill(200, 255, 220);
          if (readyStartTime > 0) {
            int elapsed = (int)((millis() - readyStartTime) / 1000);
            int remaining = 3 - elapsed;
            if (remaining > 0) {
              text("준비 완료! (" + remaining + "초뒤 시작합니다.)", width/2, msgY);
            } else {
              text("준비 완료! (곧 시작합니다.)", width/2, msgY);
            }
          } else {
            text("준비 완료!", width/2, msgY);
          }
          noStroke();
        } else if (!p1_hasInput && !p2_hasInput && noInputStartTime > 0) {
          // 둘 다 입력이 없을 때만 타이머 표시 (3초 대기 후 20초 카운트다운)
          long elapsedSinceNoInput = millis() - noInputStartTime;
          if (elapsedSinceNoInput >= 3000) {
            // 배경 박스 (그림자)
            fill(0, 0, 0, 150);
            noStroke();
            rect(width/2 - msgBoxWidth/2 + 3, msgY - msgBoxHeight/2 + 3, msgBoxWidth, msgBoxHeight, 10);
            
            // 메인 박스
            fill(80, 50, 30, 240);
            stroke(255, 180, 100, 255);
            strokeWeight(2);
            rect(width/2 - msgBoxWidth/2, msgY - msgBoxHeight/2, msgBoxWidth, msgBoxHeight, 10);
            
            // 20초 카운트다운 (3초 대기 후에만 표시)
            long countdownElapsed = elapsedSinceNoInput - 3000;
            int remainingCountdown = 20 - (int)(countdownElapsed / 1000);
            textSize(20);
            fill(255, 220, 180);
            text("두 플레이어의 입력이 없을시 " + max(0, remainingCountdown) + " 초뒤에 초기화면으로 이동합니다.", width/2, msgY);
            noStroke();
          }
          // 3초 대기 중에는 메시지 표시 안 함
        }
        break;
      }
      case STATE_READY: {
        int count = 5 - (int)((millis() - timerStart)/1000);
        
        // 카운트다운 숫자 (그림자 효과) - 더 크게
        textSize(180);
        if (koreanFont != null) {
          textFont(koreanFont);
        }
        fill(0, 0, 0, 150);
        text(str(count), width/2 + 4, height/2 - 50 + 4);
        fill(255, 255, 255);
        text(str(count), width/2, height/2 - 50);
        
        // 세트 정보 박스
        float setBoxWidth = 250;
        float setBoxHeight = 50;
        fill(0, 0, 0, 150);
        noStroke();
        rect(width/2 - setBoxWidth/2 + 2, 48, setBoxWidth, setBoxHeight, 10);
        
        fill(40, 50, 70, 240);
        stroke(150, 180, 220, 200);
        strokeWeight(2);
        rect(width/2 - setBoxWidth/2, 46, setBoxWidth, setBoxHeight, 10);
        
        textSize(28);
        fill(220, 240, 255);
        text("세트 " + currentSet + " / " + MAX_SET, width/2, 71);
        noStroke();
        
        // 실시간 손모양 표시 (점수판과 같은 X 위치, 정중앙 높이)
        if (currentHands != null) {
          float handBoxSize = 140;
          
          // 플레이어 2 박스 (왼쪽) - 점수판과 같은 X 위치
          float p2X = width * 0.15;
          float p2Y = height/2; // 정중앙
          float p2BoxTop = p2Y - handBoxSize/2;
          float p2BoxCenter = p2Y;
          float p2BoxBottom = p2Y + handBoxSize/2;
          
          fill(0, 0, 0, 120);
          noStroke();
          rect(p2X - handBoxSize/2 + 3, p2BoxTop + 3, handBoxSize, handBoxSize, 12);
          
          fill(30, 50, 80, 220);
          stroke(100, 180, 255, 200);
          strokeWeight(2);
          rect(p2X - handBoxSize/2, p2BoxTop, handBoxSize, handBoxSize, 12);
          
          // 플레이어 2 이름 (박스 위)
          textAlign(CENTER, CENTER);
          textSize(20);
          fill(180, 220, 255);
          if (koreanFont != null) {
            textFont(koreanFont);
          }
          text("플레이어 2", p2X, p2BoxTop - 20);
          
          // 손 모양 (박스 중앙) - 실시간 업데이트
          if (currentHands.p2_id != -1) {
            drawHandShape(currentHands.p2_id, p2X, p2BoxCenter, 60);
            String p2Type = getHandType(currentHands.p2_id);
            // 타입 텍스트 (박스 아래)
            textSize(18);
            if (p2Type.equals("무효")) {
              fill(255, 180, 100);
            } else {
              fill(220, 240, 255);
            }
            text(p2Type, p2X, p2BoxBottom + 25);
          } else {
            textSize(16);
            fill(200, 150, 100);
            text("인식 안됨", p2X, p2BoxCenter);
          }
          
          // 플레이어 1 박스 (오른쪽) - 점수판과 같은 X 위치
          float p1X = width * 0.85;
          float p1Y = height/2; // 정중앙
          float p1BoxTop = p1Y - handBoxSize/2;
          float p1BoxCenter = p1Y;
          float p1BoxBottom = p1Y + handBoxSize/2;
          
          fill(0, 0, 0, 120);
          noStroke();
          rect(p1X - handBoxSize/2 + 3, p1BoxTop + 3, handBoxSize, handBoxSize, 12);
          
          fill(30, 80, 40, 220);
          stroke(100, 255, 150, 200);
          strokeWeight(2);
          rect(p1X - handBoxSize/2, p1BoxTop, handBoxSize, handBoxSize, 12);
          
          // 플레이어 1 이름 (박스 위)
          textAlign(CENTER, CENTER);
          textSize(20);
          fill(180, 255, 200);
          if (koreanFont != null) {
            textFont(koreanFont);
          }
          text("플레이어 1", p1X, p1BoxTop - 20);
          
          // 손 모양 (박스 중앙) - 실시간 업데이트
          if (currentHands.p1_id != -1) {
            drawHandShape(currentHands.p1_id, p1X, p1BoxCenter, 60);
            String p1Type = getHandType(currentHands.p1_id);
            // 타입 텍스트 (박스 아래)
            textSize(18);
            if (p1Type.equals("무효")) {
              fill(255, 180, 100);
            } else {
              fill(220, 255, 240);
            }
            text(p1Type, p1X, p1BoxBottom + 25);
          } else {
            textSize(16);
            fill(200, 150, 100);
            text("인식 안됨", p1X, p1BoxCenter);
          }
          noStroke();
        }
        break;
      }
      case STATE_MATCH: {
        // 실시간 손모양 표시 (점수판과 같은 X 위치, 정중앙 높이)
        if (currentHands != null) {
          float handBoxSize = 140;
          
          // 플레이어 2 박스 (왼쪽) - 점수판과 같은 X 위치
          float p2X = width * 0.15;
          float p2Y = height/2; // 정중앙
          float p2BoxTop = p2Y - handBoxSize/2;
          float p2BoxCenter = p2Y;
          float p2BoxBottom = p2Y + handBoxSize/2;
          
          fill(0, 0, 0, 120);
          noStroke();
          rect(p2X - handBoxSize/2 + 3, p2BoxTop + 3, handBoxSize, handBoxSize, 12);
          
          fill(30, 50, 80, 220);
          stroke(100, 180, 255, 200);
          strokeWeight(2);
          rect(p2X - handBoxSize/2, p2BoxTop, handBoxSize, handBoxSize, 12);
          
          // 플레이어 2 이름 (박스 위)
          textAlign(CENTER, CENTER);
          textSize(20);
          fill(180, 220, 255);
          if (koreanFont != null) {
            textFont(koreanFont);
          }
          text("플레이어 2", p2X, p2BoxTop - 20);
          
          // 손 모양 (박스 중앙) - 실시간 업데이트
          if (currentHands.p2_id != -1) {
            drawHandShape(currentHands.p2_id, p2X, p2BoxCenter, 60);
            String p2Type = getHandType(currentHands.p2_id);
            // 타입 텍스트 (박스 아래)
            textSize(18);
            if (p2Type.equals("무효")) {
              fill(255, 180, 100);
            } else {
              fill(220, 240, 255);
            }
            text(p2Type, p2X, p2BoxBottom + 25);
          } else {
            textSize(16);
            fill(200, 150, 100);
            text("인식 안됨", p2X, p2BoxCenter);
          }
          
          // 플레이어 1 박스 (오른쪽) - 점수판과 같은 X 위치
          float p1X = width * 0.85;
          float p1Y = height/2; // 정중앙
          float p1BoxTop = p1Y - handBoxSize/2;
          float p1BoxCenter = p1Y;
          float p1BoxBottom = p1Y + handBoxSize/2;
          
          fill(0, 0, 0, 120);
          noStroke();
          rect(p1X - handBoxSize/2 + 3, p1BoxTop + 3, handBoxSize, handBoxSize, 12);
          
          fill(30, 80, 40, 220);
          stroke(100, 255, 150, 200);
          strokeWeight(2);
          rect(p1X - handBoxSize/2, p1BoxTop, handBoxSize, handBoxSize, 12);
          
          // 플레이어 1 이름 (박스 위)
          textAlign(CENTER, CENTER);
          textSize(20);
          fill(180, 255, 200);
          if (koreanFont != null) {
            textFont(koreanFont);
          }
          text("플레이어 1", p1X, p1BoxTop - 20);
          
          // 손 모양 (박스 중앙) - 실시간 업데이트
          if (currentHands.p1_id != -1) {
            drawHandShape(currentHands.p1_id, p1X, p1BoxCenter, 60);
            String p1Type = getHandType(currentHands.p1_id);
            // 타입 텍스트 (박스 아래)
            textSize(18);
            if (p1Type.equals("무효")) {
              fill(255, 180, 100);
            } else {
              fill(220, 255, 240);
            }
            text(p1Type, p1X, p1BoxBottom + 25);
          } else {
            textSize(16);
            fill(200, 150, 100);
            text("인식 안됨", p1X, p1BoxCenter);
          }
          noStroke();
        }
        break;
      }
      case STATE_RESULT: {
        // 결과 배경 박스 - 위쪽에 배치
        float resultBoxWidth = 600;
        float resultBoxHeight = 120;
        float resultBoxCenterX = width/2;
        float resultBoxCenterY = height/2 - 120; // 박스 중심 Y 좌표 (위로 올림)
        
        fill(0, 0, 0, 180);
        noStroke();
        rect(resultBoxCenterX - resultBoxWidth/2 + 4, resultBoxCenterY - resultBoxHeight/2 + 4, resultBoxWidth, resultBoxHeight, 15);
        
        // 세트 결과 표시
        color resultColor;
        if (lastResult.equals("플레이어 1 승리")) {
          resultColor = color(100, 255, 150);
          fill(30, 80, 40, 240);
        } else if (lastResult.equals("플레이어 2 승리")) {
          resultColor = color(100, 180, 255);
          fill(30, 50, 80, 240);
        } else if (lastResult.equals("무효")) {
          resultColor = color(255, 180, 100);
          fill(80, 60, 30, 240);
        } else {
          resultColor = color(255, 255, 150);
          fill(80, 80, 30, 240);
        }
        
        stroke(resultColor);
        strokeWeight(3);
        rect(resultBoxCenterX - resultBoxWidth/2, resultBoxCenterY - resultBoxHeight/2, resultBoxWidth, resultBoxHeight, 15);
        
        // 텍스트 정렬 설정
        textAlign(CENTER, CENTER);
        
        // 결과 텍스트 (박스 상단 부분)
        textSize(52);
        fill(0, 0, 0, 150);
        text(lastResult, resultBoxCenterX + 2, resultBoxCenterY - 25);
        fill(resultColor);
        text(lastResult, resultBoxCenterX, resultBoxCenterY - 25);
        
        // 점수 표시 (박스 하단 부분)
        textSize(36);
        fill(255, 255, 255);
        text("점수: " + p1_score + " - " + p2_score, resultBoxCenterX, resultBoxCenterY + 25);
        noStroke();
        
        // 판정 시점의 손모양 표시 (고정, 실시간 업데이트 안됨) - 결과 박스와 충분한 간격
        if (resultHands != null) {
          float resultHandBoxSize = 140;
          float spacing = 250; // 플레이어 간 간격
          
          // 플레이어 2 박스 (왼쪽) - 결과 박스와 충분한 간격 (더 아래로)
          float p2X = width/2 - spacing;
          float p2Y = height/2 + 150; // 결과 박스와 간격 띄우기
          float p2BoxTop = p2Y - resultHandBoxSize/2;
          float p2BoxCenter = p2Y;
          float p2BoxBottom = p2Y + resultHandBoxSize/2;
          
          fill(0, 0, 0, 120);
          noStroke();
          rect(p2X - resultHandBoxSize/2 + 3, p2BoxTop + 3, resultHandBoxSize, resultHandBoxSize, 12);
          
          fill(30, 50, 80, 220);
          stroke(100, 180, 255, 200);
          strokeWeight(2);
          rect(p2X - resultHandBoxSize/2, p2BoxTop, resultHandBoxSize, resultHandBoxSize, 12);
          
          // 플레이어 2 이름 (박스 위)
          textAlign(CENTER, CENTER);
          textSize(20);
          fill(180, 220, 255);
          if (koreanFont != null) {
            textFont(koreanFont);
          }
          text("플레이어 2", p2X, p2BoxTop - 20);
          
          // 손 모양 (박스 중앙)
          if (resultHands.p2_id != -1) {
            drawHandShape(resultHands.p2_id, p2X, p2BoxCenter, 60);
            String p2Type = getHandType(resultHands.p2_id);
            // 타입 텍스트 (박스 아래)
            textSize(18);
            if (p2Type.equals("무효")) {
              fill(255, 180, 100);
            } else {
              fill(220, 240, 255);
            }
            text(p2Type, p2X, p2BoxBottom + 25);
          } else {
            textSize(16);
            fill(200, 150, 100);
            text("인식 안됨", p2X, p2BoxCenter);
          }
          
          // 플레이어 1 박스 (오른쪽) - 결과 박스와 충분한 간격 (더 아래로)
          float p1X = width/2 + spacing;
          float p1Y = height/2 + 150; // 결과 박스와 간격 띄우기
          float p1BoxTop = p1Y - resultHandBoxSize/2;
          float p1BoxCenter = p1Y;
          float p1BoxBottom = p1Y + resultHandBoxSize/2;
          
          fill(0, 0, 0, 120);
          noStroke();
          rect(p1X - resultHandBoxSize/2 + 3, p1BoxTop + 3, resultHandBoxSize, resultHandBoxSize, 12);
          
          fill(30, 80, 40, 220);
          stroke(100, 255, 150, 200);
          strokeWeight(2);
          rect(p1X - resultHandBoxSize/2, p1BoxTop, resultHandBoxSize, resultHandBoxSize, 12);
          
          // 플레이어 1 이름 (박스 위)
          textAlign(CENTER, CENTER);
          textSize(20);
          fill(180, 255, 200);
          if (koreanFont != null) {
            textFont(koreanFont);
          }
          text("플레이어 1", p1X, p1BoxTop - 20);
          
          // 손 모양 (박스 중앙)
          if (resultHands.p1_id != -1) {
            drawHandShape(resultHands.p1_id, p1X, p1BoxCenter, 60);
            String p1Type = getHandType(resultHands.p1_id);
            // 타입 텍스트 (박스 아래)
            textSize(18);
            if (p1Type.equals("무효")) {
              fill(255, 180, 100);
            } else {
              fill(220, 255, 240);
            }
            text(p1Type, p1X, p1BoxBottom + 25);
          } else {
            textSize(16);
            fill(200, 150, 100);
            text("인식 안됨", p1X, p1BoxCenter);
          }
          noStroke();
        }
        break;
      }
      case STATE_FINAL_RESULT: {
        // 최종 결과 배경 박스
        float finalBoxWidth = 700;
        float finalBoxHeight = 200;
        float finalBoxCenterX = width/2;
        float finalBoxCenterY = height/2; // 박스 중심 Y 좌표
        
        fill(0, 0, 0, 200);
        noStroke();
        rect(finalBoxCenterX - finalBoxWidth/2 + 5, finalBoxCenterY - finalBoxHeight/2 + 5, finalBoxWidth, finalBoxHeight, 20);
        
        color finalColor;
        if (p1_score > p2_score) {
          finalColor = color(100, 255, 150);
          fill(30, 80, 40, 250);
        } else if (p2_score > p1_score) {
          finalColor = color(100, 180, 255);
          fill(30, 50, 80, 250);
        } else {
          finalColor = color(255, 255, 150);
          fill(80, 80, 30, 250);
        }
        
        stroke(finalColor);
        strokeWeight(4);
        rect(finalBoxCenterX - finalBoxWidth/2, finalBoxCenterY - finalBoxHeight/2, finalBoxWidth, finalBoxHeight, 20);
        
        // 텍스트 정렬 설정
        textAlign(CENTER, CENTER);
        
        // 최종 결과 표시
        String finalResult = "";
        if (p1_score > p2_score) {
          finalResult = "플레이어 1의 승리!";
        } else if (p2_score > p1_score) {
          finalResult = "플레이어 2의 승리!";
        } else {
          finalResult = "무승부!";
        }
        
        // 결과 텍스트 (박스 상단 부분)
        textSize(72);
        fill(0, 0, 0, 150);
        text(finalResult, finalBoxCenterX + 3, finalBoxCenterY - 50);
        fill(finalColor);
        if (koreanFont != null) {
          textFont(koreanFont);
        }
        text(finalResult, finalBoxCenterX, finalBoxCenterY - 50);
        
        // 최종 점수 표시 (박스 하단 부분)
        textSize(40);
        fill(255, 255, 255);
        text("최종 점수: " + p1_score + " - " + p2_score, finalBoxCenterX, finalBoxCenterY + 50);
        
        // 플레이어 점수도 표시
        drawPlayerScores();
        noStroke();
        break;
      }
    }
  }
}