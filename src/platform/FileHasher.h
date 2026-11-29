#pragma once

#include <QByteArray>
#include <QObject>
#include <QThreadPool>
#include <atomic>

#include "Storage.h"
#include "VolumeList.h"
#include "WatchedFileList.h"

class FileHasher : public QObject
{
    Q_OBJECT
private slots:
    void storeHash(int volumeId, const QByteArray &fileId, qint64 size, const QByteArray &sha256);
public:
    FileHasher
    (
        Storage *db, 
        VolumeList &volumes, 
        WatchedFileList &watched,
        QThreadPool &pool, 
        const std::atomic<bool> &stopping
    );

    void schedule(int volumeId, const QByteArray &fileId);
    void invalidate(int volumeId, const QByteArray &fileId);

private:
    void hashFile(int volumeId, const QByteArray &fileId, HANDLE volumeHandle);

    Storage *db_;
    VolumeList &volumes_;
    WatchedFileList &watched_;
    QThreadPool &pool_;
    const std::atomic<bool> &stopping_;
};
