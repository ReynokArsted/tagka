#pragma once

#include <QAbstractListModel>
#include <QString>
#include <QStringList>
#include <QVector>
#include <QtQml/qqmlregistration.h>
#include <QDir>
#include <QFileInfo>

#include "File.h"

class FileList: public QAbstractListModel
{
    Q_OBJECT
    QML_ANONYMOUS

public:
    enum Roles
    {
        PathRole = Qt::UserRole + 1,
        NameRole,
        IsDirRole
    };

    explicit FileList(QObject *parent = nullptr);

    int rowCount(const QModelIndex &parent = QModelIndex()) const override;
    QVariant data(const QModelIndex &index, int role) const override;
    QHash<int, QByteArray> roleNames() const override;
    void setEntries(QVector<File> entries);
    Q_INVOKABLE void renamePath(const QString &oldPath, const QString &newPath);
    Q_INVOKABLE void removePath(const QString &path);
    Q_INVOKABLE bool hasDirectory(const QStringList &paths) const;

private:
    QVector<File> m_entries;
};