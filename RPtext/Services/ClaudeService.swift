//
//  ClaudeService.swift
//  RPtext
//
//  Created by Arthur on 01/01/2026.
//  Service for communicating with Claude API with streaming support
//

import Foundation

class ClaudeService {
    private let apiKey: String
    private let baseURL = "https://api.anthropic.com/v1/messages"
    
    init(apiKey: String) {
        self.apiKey = apiKey
    }
    
    func sendMessageStreaming(
        history: [Message],
        userInput: String,
        systemPrompt: String,
        maxTokens: Int = 1024,
        onChunk: @escaping (String) -> Void,
        onComplete: @escaping () -> Void
    ) async throws {
        print("🔵 Attempting to connect to: \(baseURL)")
        
        guard let url = URL(string: baseURL) else {
            print("❌ Invalid URL")
            throw URLError(.badURL)
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(apiKey, forHTTPHeaderField: "x-api-key")
        request.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")
        
        print("🔵 API Key starts with: \(apiKey.prefix(10))...")
        
        var messages: [[String: String]] = history.map { msg in
            ["role": msg.role, "content": msg.content]
        }
        messages.append(["role": "user", "content": userInput])
        
        let body: [String: Any] = [
            "model": "claude-sonnet-4-20250514",
            "max_tokens": maxTokens,
            "system": systemPrompt,
            "messages": messages,
            "stream": true
        ]
        
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        
        print("🔵 Sending streaming request...")
        
        let (bytes, response) = try await URLSession.shared.bytes(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw URLError(.badServerResponse)
        }
        
        print("📊 Status code: \(httpResponse.statusCode)")
        
        if httpResponse.statusCode != 200 {
            throw NSError(domain: "ClaudeAPI", code: httpResponse.statusCode,
                         userInfo: [NSLocalizedDescriptionKey: "HTTP \(httpResponse.statusCode)"])
        }
        
        var buffer = ""
        
        for try await line in bytes.lines {
            guard !line.isEmpty else { continue }
            
            if line.hasPrefix("data: ") {
                let jsonString = String(line.dropFirst(6))
                
                if jsonString == "[DONE]" {
                    print("✅ Stream complete")
                    onComplete()
                    break
                }
                
                if let data = jsonString.data(using: .utf8),
                   let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
                    
                    if let type = json["type"] as? String,
                       type == "content_block_delta",
                       let delta = json["delta"] as? [String: Any],
                       let text = delta["text"] as? String {
                        
                        buffer += text
                        onChunk(text)
                    }
                    
                    if let type = json["type"] as? String,
                       type == "message_stop" {
                        print("✅ Message complete")
                        onComplete()
                        break
                    }
                }
            }
        }
    }
    
    func sendMessage(
        history: [Message],
        userInput: String,
        systemPrompt: String,
        maxTokens: Int = 1024
    ) async throws -> String {
        var fullText = ""
        
        try await sendMessageStreaming(
            history: history,
            userInput: userInput,
            systemPrompt: systemPrompt,
            maxTokens: maxTokens,
            onChunk: { chunk in
                fullText += chunk
            },
            onComplete: {}
        )
        
        return fullText
    }
}
