//
//  main.swift
//  firebaseStorageImportPhotos
//
//  Created by Yuki Suzuki on 3/31/26.
//

import Foundation
import FirebaseFirestore
import FirebaseStorage
import FirebaseCore


// Configure Firebase FIRST (top-level)
let plistPath = "/Users/yukisuzuki/Desktop/Application/firebaseStorageImportPhotos/PhotoGenerator/GoogleService-Info.plist"

guard FileManager.default.fileExists(atPath: plistPath),
      let options = FirebaseOptions(contentsOfFile: plistPath) else {
    fatalError("❌ Plist not found at: \(plistPath)")
}
// print("Current dir: \(FileManager.default.currentDirectoryPath)")
// let files = try! FileManager.default.contentsOfDirectory(atPath: ".")
FirebaseApp.configure(options: options)
print("✅ Firebase configured!")


// STEP1 : Download photos from Unsplash API
print("Start importing photos from Unsplash API ...")
let unsplashPhoto = try await fetchRandomPhoto()

guard let photoRecord = unsplashPhoto.first else {
    exit(1)
}

// STEP 2 : Save photo url info in firestore
// STEP 3 : save photo in firebase storage
print("saving the jpeg to firebase storage/firestore")
let firebaseURL = try await processUnsplashPhoto(photoRecord)
print("Saved to Firebase: \(firebaseURL)")


print("Ended importing photos from Unsplash API.")


// **** Unsplash API ****
struct PhotoRecord: Codable, Sendable {
    let id: String
    let slug: String
    let urls: Urls
    let width: Int
    let height: Int
}
struct Urls: Codable {
    let regular: String
    var regularUrl: URL { return URL(string: regular)!}
}

func fetchRandomPhoto() async throws -> [PhotoRecord] {
    
    let apikey = "TNVIzs6OL4V4UzDhkBd39WdeBX1MrRVEZaovOLXhrds"
    let endpoint = "https://api.unsplash.com/photos/random?count=1&client_id=\(apikey)"
    
    guard let url = URL(string: endpoint) else {
        print("Invalid URL")
        return [PhotoRecord]()
    }

    let (data, _) = try await URLSession.shared.data(from: url)
    let decoder = JSONDecoder()
    decoder.keyDecodingStrategy = .convertFromSnakeCase
    let responseData = try decoder.decode([PhotoRecord].self, from: data)
    
    return responseData
}
struct UnsplashPhotoDetails: Decodable {
    let id: String
    let description: String?
    let tags: [Tag]?  // ← Tags are here!
    let urls: PhotoURLs
}

struct Tag: Decodable {
    let type: String
    let title: String
}
struct PhotoURLs: Decodable {
    let regular: String
}

func fetchPhotoTags(photoID: String) async throws -> UnsplashPhotoDetails {
    let urlString = "https://api.unsplash.com/photos/\(photoID)"
    guard let url = URL(string: urlString) else { throw URLError(.badURL) }
    
    var request = URLRequest(url: url)
    request.setValue("Client-ID TNVIzs6OL4V4UzDhkBd39WdeBX1MrRVEZaovOLXhrds",
                     forHTTPHeaderField: "Authorization")
    
    let (data, _) = try await URLSession.shared.data(for: request)
    
    do {
        let detail = try JSONDecoder().decode(UnsplashPhotoDetails.self, from: data)
        return detail
    }catch {
        exit(1)
    }
    //return detail
}
// **** Unsplash API ****


// Firebase Storage, Firestore Saving photos logic
private func processUnsplashPhoto(_ photoRecord: PhotoRecord) async throws -> String {
    // 1. Download image data from Unsplash URL
    let imageURL = URL(string: photoRecord.urls.regular)!
    let (imageData, _) = try await URLSession.shared.data(from: imageURL)
    
    // get photo details
    let photoDetail = try await fetchPhotoTags(photoID: photoRecord.id)
    
    let searchTags = photoDetail.tags?.filter{ $0.type == "search" }.map{ $0.title }
    
    // 2. Use slug as filename
    let filename = photoRecord.slug + ".jpg"
    
    // 3. Upload to Firebase + save metadata
    let firebaseURL = try await uploadAndSavePhoto(
        imageData: imageData,
        filename: filename,
        tags: searchTags ?? []
    )
    
    return firebaseURL
}

private func uploadAndSavePhoto(imageData: Data, filename: String, tags: [String]) async throws -> String {
    // 1. Upload to Storage
    let ref = Storage.storage().reference().child("photos/\(filename)")
    let metadata = StorageMetadata()
    metadata.contentType = "image/jpeg"
    
    
    let _ = try await ref.putDataAsync(imageData, metadata: metadata)
    
    // 2. Get download URL right after upload
    let downloadURL = try await ref.downloadURL()
    
    // 3. Save URL to Firestore
    let photoData: [String: Any] = [
        "filename": filename,
        "url": downloadURL.absoluteString,
        "createdAt": FieldValue.serverTimestamp(),
        "tags": tags
    ]
    
    try await Firestore.firestore()
        .collection("photos")
        .document(filename)
        .setData(photoData)
    
    return downloadURL.absoluteString
}
// Firebase Storage, Firestore Saving photos logic

//
//private func generatePhotoURLs() async {
//    let storageRef = Storage.storage().reference().child("unsplash")
//
//    do {
//        let listResult = try await storageRef.listAll()
//
//        for item in listResult.items {
//            // Skip if already have URL
//            let docRef = Firestore.firestore()
//                .collection("photos")
//                .document(item.name)
//
//            let doc = try await docRef.getDocument()
//            if doc.exists { continue }
//
//            // Get URL and save to Firestore
//            let url = try await item.downloadURL()
//            try await docRef.setData([
//                "filename": item.name,
//                "url": url.absoluteString,
//                "createdAt": FieldValue.serverTimestamp()
//            ])
//            print("Saved: \(item.name)")
//        }
//    } catch {
//        print("Error: \(error)")
//    }
//}



//func loadRandomPhotoURL() async {
//    let snapshot = try await Firestore.firestore()
//        .collection("photos")
//        .getDocuments()
//
//    guard let randomDoc = snapshot.documents.randomElement() else { return }
//
//    if let urlString = randomDoc.data()["url"] as? String,
//       let url = URL(string: urlString) {
//        downloadURL = url
//    }
//}






