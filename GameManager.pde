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

  int state = STATE_IDLE;
  int[] currentRules = new int[3]; // [0]> [1], [1]> [2], [2]> [0]
  int p1_score = 0, p2_score = 0;
  int currentSet = 1;
  final int MAX_SET = 5;

  long timerStart = 0; // 타이머용

  void update(HandData hands) {
    switch(state) {
      case STATE_IDLE:
        // 양손이 모두 인식되면 게임 시작 준비
        if (hands.p1_id != -1 && hands.p2_id != -1) {
          startGame();
        }
        break;
      case STATE_RULE:
        if (millis() - timerStart > 3000) { // 3초간 룰 보여주기
          state = STATE_READY;
          timerStart = millis();
        }
        break;
      case STATE_READY:
        // 3, 2, 1 카운트다운 (3초)
        if (millis() - timerStart > 3000) {
          state = STATE_MATCH;
        }
        break;
      case STATE_MATCH:
        // 순간 포착 및 판정
        judge(hands.p1_id, hands.p2_id);
        state = STATE_RESULT;
        timerStart = millis();
        break;
      case STATE_RESULT:
        if (millis() - timerStart > 2000) { // 2초간 결과 보여주기
          if (p1_score >= (MAX_SET/2.0) || p2_score >= (MAX_SET/2.0) || currentSet > MAX_SET) {
             // 최종 승자 결정됨 -> 초기화
             resetGame();
          } else {
             // 다음 세트
             currentSet++;
             state = STATE_READY;
             timerStart = millis();
          }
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
    state = STATE_RULE;
    timerStart = millis();
  }
  
  void resetGame() {
      state = STATE_IDLE;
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
        println("Draw (Invalid Hand)");
        data.recordDraw(h1, h2); 
        return; 
    }
    
    // 2. 승패 판정
    if (h1_idx == h2_idx) {
        println("Draw (Same Hand)");
        data.recordDraw(h1, h2);
    } else if ((h1_idx == 0 && h2_idx == 1) || (h1_idx == 1 && h2_idx == 2) || (h1_idx == 2 && h2_idx == 0)) {
        // P1 승리
        p1_score++;
        data.recordMatch(h1, h2); // h1 승, h2 패
        println("P1 Wins Set " + currentSet);
    } else {
        // P2 승리
        p2_score++;
        data.recordMatch(h2, h1); // h2 승, h1 패
        println("P2 Wins Set " + currentSet);
    }
  }

  void display() {
    textAlign(CENTER, CENTER);
    textSize(32);
    fill(255);

    switch(state) {
      case STATE_IDLE:
        text("Waiting for Players...\nRaise both hands to start.", width/2, height/2);
        break;
      case STATE_RULE:
        text("New Rules for this Game:\n" + 
             binary(currentRules[0], 5) + " beats " + binary(currentRules[1], 5) + "\n" +
             binary(currentRules[1], 5) + " beats " + binary(currentRules[2], 5) + "\n" +
             binary(currentRules[2], 5) + " beats " + binary(currentRules[0], 5), width/2, height/2);
        break;
      case STATE_READY:
        int count = 3 - (int)((millis() - timerStart)/1000);
        textSize(100);
        text(count, width/2, height/2);
        textSize(32);
        text("Set " + currentSet + " / " + MAX_SET, width/2, 100);
        break;
      case STATE_RESULT:
        text("Score: " + p1_score + " - " + p2_score, width/2, height/2);
        break;
    }
  }
}