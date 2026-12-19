import Foundation
import SwiftUI
import UIKit

struct ContentView: View {
    @State private var serverURL: String = UserDefaults.standard.string(forKey: "serverURL") ?? ""
    @State private var draftURL: String = ""
    @State private var showSettings = false
    @State private var validationMessage: String?
    @StateObject private var web = WebViewProvider()

    private var resolvedURL: URL? {
        let trimmed = serverURL.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        guard let url = URL(string: trimmed),
              let scheme = url.scheme?.lowercased(),
              scheme == "http" || scheme == "https" else {
            return nil
        }
        return url
    }

    var body: some View {
        NavigationStack {
            Group {
                if let url = resolvedURL {
                    VStack(spacing: 0) {
                        WebViewContainer(web: web, url: url)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .ignoresSafeArea(edges: .bottom)

                        if let error = web.errorMessage {
                            Text(error)
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(10)
                                .background(.thinMaterial)
                        }
                    }
                } else {
                    emptyState
                }
            }
            .navigationTitle(web.pageTitle.isEmpty ? "纸砚 PDF" : web.pageTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button { web.goBack() } label: { Image(systemName: "chevron.left") }
                        .disabled(!web.canGoBack)
                    Button { web.goForward() } label: { Image(systemName: "chevron.right") }
                        .disabled(!web.canGoForward)
                    Button { web.reload() } label: { Image(systemName: "arrow.clockwise") }
                    Button { showSettings = true } label: { Image(systemName: "gearshape") }
                }
            }
            .sheet(isPresented: $showSettings) { settingsSheet }
            .alert("地址无效", isPresented: Binding(
                get: { validationMessage != nil },
                set: { if !$0 { validationMessage = nil } }
            )) {
                Button("确定", role: .cancel) { validationMessage = nil }
            } message: {
                Text(validationMessage ?? "请输入 http 或 https 地址。")
            }
        }
        .onAppear {
            if draftURL.isEmpty { draftURL = serverURL }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "doc.richtext")
                .font(.system(size: 48))
                .foregroundStyle(.secondary)
            Text("请设置服务器地址")
                .font(.title3)
            Text("输入远程访问纸砚PDF 网页的 https 地址。")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Button("设置服务器地址") { showSettings = true }
                .buttonStyle(.borderedProminent)
        }
        .padding(24)
    }

    private var settingsSheet: some View {
        NavigationStack {
            Form {
                Section("服务器地址") {
                    TextField("https://example.com/", text: $draftURL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .keyboardType(.URL)
                    Text("填写远程访问的 HTTPS 地址（末尾可带 /）。")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Section {
                    Button("保存并加载") { saveURL() }
                    Button("在 Safari 打开") { openInSafari() }
                    Button("清空", role: .destructive) {
                        serverURL = ""
                        draftURL = ""
                        web.errorMessage = nil
                    }
                }
                if !serverURL.isEmpty {
                    Section("当前地址") {
                        Text(serverURL).font(.footnote).textSelection(.enabled)
                    }
                }
            }
            .navigationTitle("设置")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("关闭") { showSettings = false }
                }
            }
            .onAppear { draftURL = serverURL }
        }
    }

    private func saveURL() {
        let trimmed = draftURL.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let url = URL(string: trimmed),
              let scheme = url.scheme?.lowercased(),
              scheme == "http" || scheme == "https" else {
            validationMessage = "请输入以 http:// 或 https:// 开头的地址。"
            return
        }
        serverURL = trimmed
        draftURL = trimmed
        UserDefaults.standard.set(trimmed, forKey: "serverURL")
        showSettings = false
    }

    private func openInSafari() {
        guard let url = resolvedURL else {
            validationMessage = "请先输入有效的地址。"
            return
        }
        UIApplication.shared.open(url)
    }
}
