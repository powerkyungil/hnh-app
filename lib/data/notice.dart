class Notice {
  final int id;
  final String title;
  final String content;
  final String date;

  Notice.fromJson(Map<String, dynamic> json)
      : id = json['id'] as int,
        title = json['title'] as String,
        content = json['content'] as String,
        date = json['date'] as String;
}

/// 최신순으로 나눠 받은 공지
typedef NoticePage = ({List<Notice> notices, bool hasMore});
