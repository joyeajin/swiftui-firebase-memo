import SwiftUI
import FirebaseAuth

struct HomeView: View {
    @ObservedObject var authViewModel: AuthViewModel
    @StateObject private var memoViewModel = MemoViewModel()

    @State private var memoText = ""
    @State private var message = ""
    @State private var textFieldID = UUID()
    @FocusState private var isMemoFieldFocused: Bool

    var body: some View {
        let userEmail = Auth.auth().currentUser?.email ?? "이메일 없음"
        let isVerified = Auth.auth().currentUser?.isEmailVerified ?? false

        ScrollView {
            VStack(spacing: 20) {
                Text("홈 화면")
                    .font(.largeTitle)

                Text("환영합니다, \(userEmail)")
                    .font(.headline)
                    .foregroundColor(.purple)

                Text(isVerified ? "이메일 인증 완료" : "이메일 미인증")
                    .foregroundColor(isVerified ? .green : .orange)

                Button {
                    refreshVerificationStatus()
                } label: {
                    Text("인증 상태 새로고침")
                        .foregroundColor(.white)
                        .padding()
                        .frame(maxWidth: .infinity)
                        .background(Color.blue)
                        .cornerRadius(8)
                }

                Button {
                    sendVerificationEmail()
                } label: {
                    Text("인증 메일 다시 보내기")
                        .foregroundColor(.white)
                        .padding()
                        .frame(maxWidth: .infinity)
                        .background(Color.orange)
                        .cornerRadius(8)
                }

                TextField("메모 입력", text: $memoText)
                    .id(textFieldID)
                    .padding()
                    .background(Color(.secondarySystemBackground))
                    .cornerRadius(8)
                    .focused($isMemoFieldFocused)
                    .autocorrectionDisabled(true)
                    .textInputAutocapitalization(.never)

                Button {
                    saveMemo()
                } label: {
                    Text("메모 저장")
                        .foregroundColor(.white)
                        .padding()
                        .frame(maxWidth: .infinity)
                        .background(Color.green)
                        .cornerRadius(8)
                }

                if !message.isEmpty {
                    Text(message)
                        .foregroundColor(.red)
                }

                VStack(alignment: .leading, spacing: 12) {
                    Text("메모 목록")
                        .font(.headline)

                    List {
                        ForEach(memoViewModel.memos) { memo in
                            Text(memo.text)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.vertical, 8)
                        }
                        .onDelete(perform: memoViewModel.deleteMemo)
                    }
                    .frame(height: 260)
                }
                .onAppear {
                    memoViewModel.listenMemos()
                }


                Button {
                    logout()
                } label: {
                    Text("로그아웃")
                        .foregroundColor(.white)
                        .padding()
                        .frame(maxWidth: .infinity)
                        .background(Color.red)
                        .cornerRadius(8)
                }
            }
            .padding()
        }
    }

    private func saveMemo() {
        let trimmedText = memoText.trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard !trimmedText.isEmpty else {
            DispatchQueue.main.async{
                message = "메모를 입력하세요."
            }
            
            return
        }

        memoViewModel.saveMemo(text: trimmedText) { error in
            DispatchQueue.main.async {
                if let error = error {
                    message = "저장 실패: \(error.localizedDescription)"
                } else {
                    message = "저장 성공!"
                    isMemoFieldFocused = false
                    memoText = ""
                    textFieldID = UUID()
                }
            }
        }
    }


    private func logout() {
        do {
            try Auth.auth().signOut()
        } catch {
            message = "로그아웃 실패: \(error.localizedDescription)"
        }
    }

    private func refreshVerificationStatus() {
        Auth.auth().currentUser?.reload { error in
            DispatchQueue.main.async {
                if let error = error {
                    message = "새로고침 실패: \(error.localizedDescription)"
                } else {
                    message = "인증 상태 재확인 완료."
                }
            }
        }
    }

    private func sendVerificationEmail() {
        Auth.auth().currentUser?.sendEmailVerification { error in
            DispatchQueue.main.async {
                if let error = error {
                    message = "메일 전송 실패: \(error.localizedDescription)"
                } else {
                    message = "인증 메일을 다시 보냈어요."
                }
            }
        }
    }
}
