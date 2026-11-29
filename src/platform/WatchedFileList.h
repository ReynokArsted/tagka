#pragma once

#include <QByteArray>
#include <QFileInfo>
#include <QHash>
#include <QList>
#include <QMutex>
#include <QMutexLocker>
#include <QString>

#include "System.h"

struct WatchedFile
{
    QByteArray systemId;
    QString path;                           
    QString userPath;                    
    bool inTrash = false;
    int volumeId = 0;
    qint64 size = 0;                
    QByteArray sha256;                    

    bool isValid() const { return !systemId.isEmpty(); }
    QString shownPath() const { return userPath.isEmpty() ? path : userPath; }
};

class WatchedFileList
{
public:
    WatchedFileList() = default;
    WatchedFileList(const WatchedFileList &) = delete;
    WatchedFileList &operator=(const WatchedFileList &) = delete;

    static QByteArray key(int volumeId, const QByteArray &id);
    bool add(int volumeId, const QByteArray &id, const QString &path);
    WatchedFile find(int volumeId, const QByteArray &id) const;

    QList<WatchedFile> snapshot() const;
    void setHash(int volumeId, const QByteArray &id, qint64 size, const QByteArray &sha256);
    void setTrash
    (
        int volumeId, 
        const QByteArray &id, 
        bool inTrash,
        const QString &path, 
        const QString &userPath
    );
    void remove(int volumeId, const QByteArray &id);

private:
    mutable QMutex mutex_;
    QHash<QByteArray, WatchedFile> files_;
};
