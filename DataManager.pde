// =========================================
// Data Manager
// =========================================

class DataManager {
  HandSpecies[] species = new HandSpecies[32];
  int totalGames = 0;

  DataManager() {
    for (int i=0; i<32; i++) species[i] = new HandSpecies(i);
  }

  void loadData() {
    // TODO: data.json 파일이 존재하면 불러오기
    // 예: JSONObject json = loadJSONObject("data.json");
    println("Data loaded (placeholder)");
  }

  void saveData() {
    // TODO: 현재 species 데이터를 data.json 파일로 저장하기
    // 예: saveJSONObject(json, "data/data.json");
    println("Data saved (placeholder)");
  }

  void recordMatch(int winnerId, int loserId) {
    if (winnerId != -1) {
      species[winnerId].wins++;
      species[winnerId].matches++;
    }
    if (loserId != -1) {
      species[loserId].matches++;
    }
    totalGames++;
    updateAllScores();
  }
  
  void recordDraw(int id1, int id2) {
      if(id1 != -1) species[id1].matches++;
      if(id2 != -1) species[id2].matches++;
      totalGames++;
      updateAllScores();
  }

  void updateAllScores() {
    for (HandSpecies s : species) s.updateScore(totalGames);
  }
  
  // 종합 점수 상위 3개 반환
  HandSpecies[] getTop3() {
      // 간단한 정렬을 위해 임시 리스트 사용
      ArrayList<HandSpecies> sortedList = new ArrayList<HandSpecies>();
      for(HandSpecies s : species) sortedList.add(s);
      
      // 점수 내림차순 정렬 (람다식 활용)
      sortedList.sort((s1, s2) -> Float.compare(s2.score, s1.score));
      
      HandSpecies[] top3 = new HandSpecies[3];
      for(int i=0; i<3; i++) top3[i] = sortedList.get(i);
      return top3;
  }
}