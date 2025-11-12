import cv2
import mediapipe as mp
from pythonosc import udp_client

# --- 설정 ---
OSC_IP = "127.0.0.1"  # 로컬 호스트
OSC_PORT = 12000      # Processing에서 들을 포트

# --- MediaPipe 초기화 ---
mp_hands = mp.solutions.hands
mp_drawing = mp.solutions.drawing_utils
hands = mp_hands.Hands(
    max_num_hands=2,
    min_detection_confidence=0.7,
    min_tracking_confidence=0.5
)

# --- OSC 클라이언트 초기화 ---
client = udp_client.SimpleUDPClient(OSC_IP, OSC_PORT)

def get_finger_state(hand_landmarks):
    """
    한 손의 랜드마크를 받아 5비트 정수 ID(0~31)를 반환합니다.
    비트 순서: 엄지(16) - 검지(8) - 중지(4) - 약지(2) - 새끼(1)
    예: 주먹(00000) = 0, 보(11111) = 31, 가위(01100) = 12
    """
    # 손가락 끝과 마디 인덱스
    tips = [4, 8, 12, 16, 20]
    dips = [3, 7, 11, 15, 19] # 엄지는 IP, 나머지는 DIP 관절 기준

    state = 0
    
    # 엄지: x좌표 비교 (손바닥 방향에 따라 다를 수 있음, 단순화된 버전)
    # 더 정확한 판별을 위해서는 손목(0)과 비교하거나 벡터 내적 사용 권장
    # 여기서는 y좌표 기준으로 단순화 (일반적인 '따봉' 자세 고려)
    if hand_landmarks.landmark[tips[0]].y < hand_landmarks.landmark[dips[0]].y:
        state |= (1 << 4) # 16 더하기

    # 나머지 네 손가락: y좌표 비교 (손가락 끝이 마디보다 위에 있으면 펴진 것)
    for i in range(1, 5):
        if hand_landmarks.landmark[tips[i]].y < hand_landmarks.landmark[dips[i]].y:
            state |= (1 << (4 - i))

    return state

# --- 메인 루프 ---
cap = cv2.VideoCapture(0) # 웹캠 열기 (0번 장치)

while cap.isOpened():
    success, image = cap.read()
    if not success:
        continue

    # 성능 향상을 위해 이미지 쓰기 금지 및 RGB 변환
    image.flags.writeable = False
    image = cv2.cvtColor(image, cv2.COLOR_BGR2RGB)
    results = hands.process(image)

    # 그리기 위해 다시 BGR 변환
    image.flags.writeable = True
    image = cv2.cvtColor(image, cv2.COLOR_RGB2BGR)

    p1_id = -1
    p2_id = -1

    if results.multi_hand_landmarks:
        for i, hand_landmarks in enumerate(results.multi_hand_landmarks):
            # 손 관절 그리기
            mp_drawing.draw_landmarks(
                image, hand_landmarks, mp_hands.HAND_CONNECTIONS)
            
            # 어느 쪽 손인지 판별 (왼쪽/오른쪽) - 화면 기준
            # player 1(왼쪽), player 2(오른쪽)으로 가정
            cx = hand_landmarks.landmark[0].x # 손목의 x 좌표 (0.0 ~ 1.0)
            
            hand_id = get_finger_state(hand_landmarks)

            if cx < 0.5: # 화면 왼쪽에 있는 손 -> Player 1
                p1_id = hand_id
                cv2.putText(image, f"P1: {p1_id}", (50, 50), 
                            cv2.FONT_HERSHEY_SIMPLEX, 1, (0, 255, 0), 2)
            else: # 화면 오른쪽에 있는 손 -> Player 2
                p2_id = hand_id
                cv2.putText(image, f"P2: {p2_id}", (int(image.shape[1]*0.6), 50), 
                            cv2.FONT_HERSHEY_SIMPLEX, 1, (0, 0, 255), 2)

    # OSC 메시지 전송
    client.send_message("/hands", [p1_id, p2_id])

    # 화면 출력
    cv2.imshow('MediaPipe Hands (Tracker)', image)
    if cv2.waitKey(5) & 0xFF == 27: # ESC 키로 종료
        break

cap.release()
cv2.destroyAllWindows()