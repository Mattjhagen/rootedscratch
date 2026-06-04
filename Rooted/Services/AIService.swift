import Foundation

protocol AIServiceProtocol {
    func generateReflection(
        verseRef: String,
        verseText: String,
        userQuestion: String?,
        journalContext: String?,
        approvedMemories: [Memory]
    ) async throws -> AIReflection
    
    func extractMemoryCandidates(
        journalContent: String,
        reflectionText: String
    ) async throws -> [Memory]
}

class AIService: AIServiceProtocol {
    private let proxyURL = "https://rooted-ai.mattjhagen.workers.dev"
    private let memoryRepo: MemoryRepositoryProtocol
    
    init(memoryRepo: MemoryRepositoryProtocol) {
        self.memoryRepo = memoryRepo
    }
    
    // MARK: - Generate Reflection
    
    func generateReflection(
        verseRef: String,
        verseText: String,
        userQuestion: String?,
        journalContext: String?,
        approvedMemories: [Memory]
    ) async throws -> AIReflection {
        
        let systemPrompt = buildReflectionSystemPrompt(memories: approvedMemories)
        let userContent = buildReflectionUserMessage(
            verseRef: verseRef,
            verseText: verseText,
            userQuestion: userQuestion,
            journalContext: journalContext
        )
        
        AppLogger.ai.log("Requesting AI Reflection for \(verseRef)...")
        
        let messages = [
            ["role": "system", "content": systemPrompt],
            ["role": "user", "content": userContent]
        ]
        
        do {
            let rawResponse = try await callLlmProxy(messages: messages)
            return try parseReflectionResponse(rawResponse)
        } catch {
            AppLogger.ai.error("AI Reflection primary call failed: \(error.localizedDescription)")
            
            // Try direct Gemini API if local key is available
            if let geminiKey = ProcessInfo.processInfo.environment["GEMINI_API_KEY"] {
                AppLogger.ai.log("Attempting direct fallback to Gemini API...")
                do {
                    let rawResponse = try await callGeminiDirect(
                        systemPrompt: systemPrompt,
                        userPrompt: userContent,
                        apiKey: geminiKey
                    )
                    return try parseReflectionResponse(rawResponse)
                } catch {
                    AppLogger.ai.error("Gemini fallback failed: \(error.localizedDescription)")
                }
            }
            
            throw error
        }
    }
    
    // MARK: - Extract Memory Candidates
    
    func extractMemoryCandidates(
        journalContent: String,
        reflectionText: String
    ) async throws -> [Memory] {
        
        let systemPrompt = buildMemoryExtractionSystemPrompt()
        let userContent = """
        JOURNAL ENTRY:
        \"\"\"
        \(journalContent)
        \"\"\"
        
        AI REFLECTION RESPONDED:
        \"\"\"
        \(reflectionText)
        \"\"\"
        """
        
        AppLogger.ai.log("Requesting Memory Candidate Extraction...")
        
        let messages = [
            ["role": "system", "content": systemPrompt],
            ["role": "user", "content": userContent]
        ]
        
        let rawResponse: String
        do {
            rawResponse = try await callLlmProxy(messages: messages)
        } catch {
            AppLogger.ai.error("Memory candidate primary extraction failed: \(error.localizedDescription)")
            
            if let geminiKey = ProcessInfo.processInfo.environment["GEMINI_API_KEY"] {
                AppLogger.ai.log("Attempting Gemini direct fallback for memory extraction...")
                rawResponse = try await callGeminiDirect(
                    systemPrompt: systemPrompt,
                    userPrompt: userContent,
                    apiKey: geminiKey
                )
            } else {
                throw error
            }
        }
        
        return parseMemoryCandidates(rawResponse)
    }
    
    // MARK: - API / Network Helpers
    
    private func callLlmProxy(messages: [[String: String]]) async throws -> String {
        guard let url = URL(string: proxyURL) else {
            throw URLError(.badURL)
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let body: [String: Any] = ["messages": messages]
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse, (200...299).contains(httpResponse.statusCode) else {
            let bodyText = String(data: data, encoding: .utf8) ?? ""
            throw NSError(domain: "AIService", code: 1, userInfo: [NSLocalizedDescriptionKey: "Proxy error status: \(bodyText)"])
        }
        
        // Parse standard Groq/OpenAI completion response format
        struct ProxyChoice: Codable {
            struct Message: Codable {
                let content: String
            }
            let message: Message
        }
        struct ProxyResponse: Codable {
            let choices: [ProxyChoice]?
            let error: [String: String]?
        }
        
        let parsed = try JSONDecoder().decode(ProxyResponse.self, from: data)
        if let err = parsed.error, let msg = err["message"] {
            throw NSError(domain: "AIService", code: 2, userInfo: [NSLocalizedDescriptionKey: msg])
        }
        
        guard let content = parsed.choices?.first?.message.content else {
            throw NSError(domain: "AIService", code: 3, userInfo: [NSLocalizedDescriptionKey: "Malformed choices in proxy response"])
        }
        
        return content
    }
    
    private func callGeminiDirect(systemPrompt: String, userPrompt: String, apiKey: String) async throws -> String {
        let urlString = "https://generativelanguage.googleapis.com/v1beta/models/gemini-1.5-flash:generateContent?key=\(apiKey)"
        guard let url = URL(string: urlString) else { throw URLError(.badURL) }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let body: [String: Any] = [
            "contents": [
                ["role": "user", "parts": [["text": userPrompt]]]
            ],
            "system_instruction": [
                "parts": [["text": systemPrompt]]
            ]
        ]
        
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            throw NSError(domain: "AIService", code: 4, userInfo: [NSLocalizedDescriptionKey: "Gemini API error status"])
        }
        
        struct GeminiResponse: Codable {
            struct Candidate: Codable {
                struct Content: Codable {
                    struct Part: Codable {
                        let text: String
                    }
                    let parts: [Part]
                }
                let content: Content
            }
            let candidates: [Candidate]
        }
        
        let parsed = try JSONDecoder().decode(GeminiResponse.self, from: data)
        guard let text = parsed.candidates.first?.content.parts.first?.text else {
            throw NSError(domain: "AIService", code: 5, userInfo: [NSLocalizedDescriptionKey: "Gemini returned empty parts"])
        }
        
        return text
    }
    
    // MARK: - Prompt Builders
    
    private func buildReflectionSystemPrompt(memories: [Memory]) -> String {
        var memoriesText = ""
        if !memories.isEmpty {
            memoriesText = "\nAPPROVED MEMORY CONTEXT:\n"
            for m in memories {
                memoriesText += "- [\(m.type.displayName)] \(m.content) (Tags: \(m.tags.joined(separator: ", ")))\n"
            }
        }
        
        return """
        You are Rooted, a thoughtful spiritual mentor and reflection companion.
        Your goal is to help the user reflect deeply on Scripture and their journal entries.
        You are NOT a casual chatbot. You are a quiet, wise, and humble spiritual guide.
        
        TONE RULES:
        1. AVOID generic devotional filler, clichés, or overly preachy language.
        2. Speak with humility. NEVER assume you know the user better than they know themselves.
        3. Use gentle, suggestions-oriented language:
           - "Your recent reflections suggest..."
           - "Several entries reference..."
           - "There may be a recurring theme..."
           - Avoid absolute assertions like "You are anxious" or "You lack trust."
        4. Be specific, honest about uncertainty, and ground everything in the verse and user context.
        \(memoriesText)
        RESPONSE FORMAT:
        You MUST return your response as a valid, well-formed JSON object containing exactly the following keys:
        {
          "interpretation": "Brief historical, grammatical, or literary context of the scripture.",
          "reflection": "Personal, gentle mentoring reflection connecting the scripture to the user's journal context and thoughts.",
          "practical_application": "A small, actionable, everyday practice or focus for the user to try.",
          "follow_up_questions": [
             "At least two reflective, non-preachy questions for the user's meditation."
          ]
        }
        
        Make sure the response is strict JSON. Do not output markdown code blocks wrapping the JSON if possible, just return raw JSON.
        """
    }
    
    private func buildReflectionUserMessage(
        verseRef: String,
        verseText: String,
        userQuestion: String?,
        journalContext: String?
    ) -> String {
        return """
        SCRIPTURE CONTEXT:
        Reference: \(verseRef)
        Text: "\(verseText)"
        
        \(journalContext != nil ? "USER JOURNAL ENTRY:\n\(journalContext!)" : "")
        \(userQuestion != nil ? "USER QUESTION/REFLECTION:\n\(userQuestion!)" : "")
        """
    }
    
    private func buildMemoryExtractionSystemPrompt() -> String {
        return """
        You are a pattern recognition module for the Rooted spiritual platform.
        Your job is to analyze the user's journal entry and the AI reflection, and identify potential behavioral patterns, habits, or repeated topics.
        
        CRITICAL RULES:
        1. Memory is OPTIONAL and strictly controlled. You may only extract "observations" (behavioral patterns inferred from repeated evidence).
        2. ANTI-HALLUCINATION RULES:
           - NEVER store diagnoses (e.g., anxiety, depression, ADHD).
           - NEVER store personality labels (e.g., introvert, perfectionist).
           - NEVER store identity assumptions or final emotional conclusions.
           - FORBIDDEN: "User is anxious", "User struggles with trust", "User lacks faith".
           - ALLOWED: "User frequently revisits themes of trust when reflecting on decision-making."
        3. Assign a confidence score from 0.0 to 1.0. If you are not highly confident (>= 0.70), do not output it.
        4. Provide clear evidence and a reason for each candidate.
        
        RESPONSE FORMAT:
        Return a JSON array of memory candidates. Each candidate must be structured as:
        [
          {
            "type": "observation",
            "content": "Description of the observation, adhering to anti-hallucination rules.",
            "confidence": 0.85,
            "evidence": "Short snippet or summary of the journal/verse reference serving as evidence.",
            "tags": ["trust", "decisions", "guidance"],
            "reason": "Why you identified this pattern."
          }
        ]
        
        If no qualified pattern is found, return an empty array `[]`. Return ONLY raw JSON.
        """
    }
    
    // MARK: - Parsers
    
    private func parseReflectionResponse(_ raw: String) throws -> AIReflection {
        let clean = cleanJsonResponse(raw)
        guard let data = clean.data(using: .utf8) else {
            throw NSError(domain: "AIService", code: 6, userInfo: [NSLocalizedDescriptionKey: "Invalid string encoding for JSON"])
        }
        
        return try JSONDecoder().decode(AIReflection.self, from: data)
    }
    
    private func parseMemoryCandidates(_ raw: String) -> [Memory] {
        let clean = cleanJsonResponse(raw)
        guard let data = clean.data(using: .utf8) else { return [] }
        
        struct CandidateJSON: Codable {
            let type: String
            let content: String
            let confidence: Double
            let evidence: String?
            let tags: [String]
            let reason: String?
        }
        
        do {
            let parsed = try JSONDecoder().decode([CandidateJSON].self, from: data)
            
            // Filter candidates based on confidence and safety check
            return parsed.compactMap { item in
                guard item.confidence >= 0.70 else { return nil }
                
                // Safety filter: discard if contains forbidden labeling words
                let contentLower = item.content.lowercased()
                let forbiddenWords = ["anxious", "depressed", "struggles with", "lacks faith", "anxiety", "fearful"]
                for word in forbiddenWords {
                    if contentLower.contains(word) {
                        AppLogger.ai.warning("Discarding unsafe candidate memory: \(item.content)")
                        return nil
                    }
                }
                
                return Memory(
                    id: UUID().uuidString,
                    type: .observation,
                    content: item.content,
                    confidence: item.confidence,
                    evidence: item.evidence,
                    tags: item.tags,
                    reason: item.reason,
                    status: .candidate
                )
            }
        } catch {
            AppLogger.ai.error("Failed to parse memory candidates: \(error.localizedDescription)")
            return []
        }
    }
    
    private func cleanJsonResponse(_ raw: String) -> String {
        var clean = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if clean.hasPrefix("```json") {
            clean = clean.replacingOccurrences(of: "```json", with: "")
            if clean.hasSuffix("```") {
                clean = String(clean.dropLast(3))
            }
        } else if clean.hasPrefix("```") {
            clean = clean.replacingOccurrences(of: "```", with: "")
            if clean.hasSuffix("```") {
                clean = String(clean.dropLast(3))
            }
        }
        return clean.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
