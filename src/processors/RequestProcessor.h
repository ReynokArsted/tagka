#pragma once

#include <QObject>
#include <QFutureWatcher>
#include <QString>
#include <QtQml/qqmlregistration.h>

#include "FileList.h"
#include "PathsProcessor.h"
#include "TagsProcessor.h"

class Storage;

class RequestProcessor : public QObject
{
    Q_OBJECT
    QML_ELEMENT

    Q_PROPERTY(FileList  *files READ files CONSTANT)
    Q_PROPERTY(PathsProcessor *paths READ paths CONSTANT)
    Q_PROPERTY(TagsProcessor  *tags  READ tags  NOTIFY tagsChanged)
    Q_PROPERTY(Storage *storage READ storage WRITE setStorage NOTIFY storageChanged)
    Q_PROPERTY(bool searching READ searching NOTIFY searchingChanged)

signals:
    void errorOccurred(const QString &message, bool critical);
    void tagsChanged();
    void storageChanged();
    void searchingChanged();

public:
    explicit RequestProcessor(QObject *parent = nullptr);

    FileList  *files() const { return m_files; }
    PathsProcessor *paths() const { return m_paths; }
    TagsProcessor  *tags()  const { return m_tags; }

    Storage *storage() const { return m_storage; }
    void setStorage(Storage *db);
    bool searching() const { return m_searching; }

    Q_INVOKABLE void doRequest(const QString &input);
    Q_INVOKABLE void updateCandidates(const QString &input);
    Q_INVOKABLE void clearCandidates();
    Q_INVOKABLE void refreshPendingSearch();

private:
    struct Request
    {
        QString input;
        bool candidates;
    };

    struct Result
    {
        std::optional<QVector<File>> entries;
        QString error;
        bool critical = false;
    };

    void submit(Request request);
    void startPending();
    void finishSearch();
    void setSearching(bool searching);

    FileList  *m_files;
    PathsProcessor *m_paths;
    TagsProcessor  *m_tags = nullptr;
    Storage *m_storage = nullptr;
    QFutureWatcher<Result> m_watcher;
    std::optional<Request> m_running;
    std::optional<Request> m_pending;
    bool m_discardRunning = false;
    bool m_searching = false;
};
