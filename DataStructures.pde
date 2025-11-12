// =========================================
// Interfaces & Data Structures
// =========================================

class HandData {
  int p1_id = -1; // -1: 인식 안됨
  int p2_id = -1;
}

interface IHandTracker {
  void setup();
  void update();
  HandData getHands();
}

// 손 모양 데이터 (진화의 주체)
class HandSpecies {
  int id;       // 0~31
  int wins = 0;
  int matches = 0;
  float score = 0; // 종합 점수

  HandSpecies(int id) { this.id = id; }

  void updateScore(int totalGames) {
    if (matches == 0 || totalGames == 0) {
      score = 0;
      return;
    }
    float winRate = (float)wins / matches;
    float freq = (float)matches / totalGames;
    // 종합 점수 공식: 승률 60% + 빈도 40%
    score = (winRate * 0.6) + (freq * 0.4);
  }
}